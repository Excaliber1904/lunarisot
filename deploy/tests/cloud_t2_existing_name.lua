-- Cloud T2 (2026-10-17; finding T2-06 of deploy/reviews/cloud/t2/FINDINGS.md): Game.getExistingPlayerName
-- (data/libs/functions/game.lua; !transfer, the bank NPCs, /addmoney) asked the database whether the name exists, then
-- called Game.getNormalizedPlayerName for its spelling, which loads the whole offline character
-- (Game::getPlayerByName(name, true): IOLoginData::loadPlayerByName, its inventory, depot, inbox, storages, prey...).
-- !transfer does it before the balance check and has no cooldown: any player could make the game thread load a big
-- character again and again. Now the spelling comes from the same row. The function runs alone with stand-ins that
-- count the full loads. Checks whose text starts with "[fault]" fail on the file before the fix; the others pass on
-- both. Outside the server, with LuaJIT:
--   luajit cloud_t2_existing_name.lua <data/libs/functions/game.lua>
local path = assert(arg[1])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

local handle = assert(io.open(path, "r"))
local src = handle:read("*a")
handle:close()
local fn = src:match("\n(function Game%.getExistingPlayerName%(name%)\n.-\nend)\n")
if not check(fn ~= nil, "Game.getExistingPlayerName is in the file") then
	print("DONE")
	return
end

-- the characters in the database (MariaDB compares names without case)
local stored = { ["kael duskmoor"] = "Kael Duskmoor", ["bot tester 5"] = "Bot Tester 5" }
local fullLoads, open = 0, 0
db = {
	escapeString = function(s) return "'" .. tostring(s):gsub("'", "''") .. "'" end,
	storeQuery = function(q)
		local name = q:match("WHERE `name` = '(.-)'")
		local row = name and stored[name:gsub("''", "'"):lower()]
		if not row then
			return false
		end
		open = open + 1
		return row
	end,
}
Result = {
	getString = function(id, column) return column == "name" and id or "" end,
	getNumber = function() return 1 end,
	free = function() open = open - 1 end,
}
Game = {
	getNormalizedPlayerName = function(name)
		fullLoads = fullLoads + 1 -- IOLoginData::loadPlayerByName for a character not online
		return stored[name:lower()]
	end,
}
function string.trim(s)
	return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end
assert(loadstring(fn))()

check(Game.getExistingPlayerName("  kael duskmoor ") == "Kael Duskmoor", "an offline character: its name as written (as before)")
check(Game.getExistingPlayerName("Nobody Xqz") == nil, "a name nobody has: nil (as before)")
check(Game.getExistingPlayerName("") == nil and Game.getExistingPlayerName(nil) == nil and Game.getExistingPlayerName(string.rep("a", 51)) == nil, "empty, none, or longer than 50: nil (as before)")
check(Game.getExistingPlayerName("x' OR '1'='1") == nil, "a quote in the name stays inside the string")
fullLoads = 0
for _ = 1, 25 do
	Game.getExistingPlayerName("bot tester 5")
end
check(fullLoads == 0, "[fault] 25 name checks of an offline character in one second load no character (" .. fullLoads .. " full loads)")
check(open == 0, "every result is freed (" .. open .. " open)")
print("DONE")
