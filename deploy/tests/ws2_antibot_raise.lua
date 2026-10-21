-- The website stability 2 chat (2026-10-21; S-01, the cloud T4-01 review's game-side point): AntiBot.raise
-- (data/libs/systems/anti_bot.lua) leaves a GM's review saved in between alone. It read a flag's status, then wrote
-- `UPDATE ... WHERE id = <flag>`: a GM's "Banned" saved on the website between the read and the write was turned back
-- to "open" when the read had seen "cleared" past reopenDays. Outside the server, with LuaJIT and stubs: a stand-in
-- database holds one flag row and applies an UPDATE's WHERE as MariaDB would; the GM's save lands right after the read.
-- Run by ws2_antibot_raise.php:
--   luajit ws2_antibot_raise.lua <data/libs/systems/anti_bot.lua>
local file = assert(arg[1])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

local now = 2000000000
local row -- the one flag: id 5
local afterRead -- what "another GM" does right after the raise's read

local function apply(q)
	local sets, where = q:match("^UPDATE `lunaris_bot_flags` SET (.-) WHERE (.+)$")
	if not sets then
		return true
	end
	-- MariaDB's WHERE: the id, and the status when the statement names one
	if tonumber(where:match("`id` = (%d+)")) ~= row.id then
		return true
	end
	local wanted = where:match("`status` = '(%a+)'")
	if wanted and wanted ~= row.status then
		return true -- no row matched
	end
	for column, value in sets:gmatch("`(%a+)` = ([^,]+)") do
		if column == "status" then
			row.status = value:match("'(%a+)'")
		elseif column == "level" then
			row.level = tonumber(value)
		end
	end
	return true
end

local results, nextId = {}, 0
db = {
	query = function(q)
		return apply(q)
	end,
	storeQuery = function(q)
		if q:find("^SELECT `id`, `level`, `status`") and row then
			nextId = nextId + 1
			results[nextId] = { id = row.id, level = row.level, status = row.status, reviewed_at = row.reviewed_at, reviewed_level = row.reviewed_level }
			if afterRead then
				afterRead()
				afterRead = nil
			end
			return nextId
		end
		return false
	end,
	asyncQuery = function() end,
	escapeString = function(s)
		return "'" .. s .. "'"
	end,
}
Result = {
	getNumber = function(id, column)
		return tonumber(results[id][column]) or 0
	end,
	getString = function(id, column)
		return tostring(results[id][column])
	end,
	free = function() end,
}
configManager = {
	getString = function()
		return "06:00:00"
	end,
}
configKeys = { GLOBAL_SERVER_SAVE_TIME = 1 }
logger = { info = function() end, warn = function() end, error = function() end }
Game = {
	getPlayers = function()
		return {}
	end,
	convertIpToString = function(ip)
		return tostring(ip)
	end,
}
MESSAGE_ADMINISTRATOR = 1

dofile(file)
local subject = { playerId = 15, accountId = 7, name = "Bot Tester Two", ip = 0, ipKey = 0 }

do -- a false alarm past reopenDays reopens, as the game intends
	row = { id = 5, level = 1, status = "cleared", reviewed_at = now - 8 * 86400, reviewed_level = 1 }
	AntiBot.raise("hunting", subject, 1, "9 hours of hunting without a break", "", now)
	check(row.status == "open", "a false alarm older than reopenDays reopens (" .. row.status .. ")")
end

do -- a GM bans in between: the ban stays
	row = { id = 5, level = 1, status = "cleared", reviewed_at = now - 8 * 86400, reviewed_level = 1 }
	afterRead = function()
		row.status = "banned"
	end
	AntiBot.raise("hunting", subject, 2, "13 hours of hunting without a break", "", now)
	check(row.status == "banned", "[raise] a GM's \"Banned\" saved between the raise's read and its write stays (" .. row.status .. ")")
end

do -- a GM keeps watching in between an open flag's raise: the GM's status stays
	row = { id = 5, level = 1, status = "open", reviewed_at = 0, reviewed_level = 0 }
	afterRead = function()
		row.status = "cleared"
	end
	AntiBot.raise("hunting", subject, 2, "13 hours of hunting without a break", "", now)
	check(row.status == "cleared" and row.level == 1, "[raise] a GM's \"False alarm\" saved in between is not raised over (" .. row.status .. ", level " .. row.level .. ")")
end

do -- an open flag is still raised as before
	row = { id = 5, level = 1, status = "open", reviewed_at = 0, reviewed_level = 0 }
	AntiBot.raise("hunting", subject, 2, "13 hours of hunting without a break", "", now)
	check(row.status == "open" and row.level == 2, "an open flag is raised to review as before (" .. row.status .. ", level " .. row.level .. ")")
end

print("DONE")
