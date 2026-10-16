-- The quality backlog chat (2026-10-15, part D6; the quality review's (11)): two tables keyed by player stay bounded:
-- !report's 2-second wait per reporter (anti_bot.lua reportExhaust) and the stack hint's last hint per player
-- (tibiaot_stack_hint.lua). Outside the server, with LuaJIT and stubs. Run by qb_bounded_tables.php:
--   luajit qb_bounded_tables.lua <data/libs/systems/anti_bot.lua> <data/scripts/eventcallbacks/player/tibiaot_stack_hint.lua>
local antiBotFile, stackHintFile = assert(arg[1]), assert(arg[2])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

local function count(t)
	local n = 0
	for _ in pairs(t or {}) do
		n = n + 1
	end
	return n
end

db = {
	query = function()
		return true
	end,
	storeQuery = function()
		return false
	end,
	asyncQuery = function() end,
	escapeString = function(s)
		return "'" .. s .. "'"
	end,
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
	getWorldType = function()
		return 1
	end,
}
WORLD_TYPE_NO_PVP, TILESTATE_PROTECTIONZONE, MESSAGE_FAILURE, MESSAGE_ADMINISTRATOR = 1, 2, 3, 4
EventCallback = function()
	return { register = function() end }
end

dofile(antiBotFile)
dofile(stackHintFile)

local function reporter(guid)
	return {
		getGuid = function()
			return guid
		end,
		getLevel = function()
			return 100
		end,
		getAccountId = function()
			return guid
		end,
	}
end

do -- [bounded] !report: 200 reporters within a minute, then one more a minute later: the wait table keeps one entry
	local now = 1760000000
	for guid = 1, 200 do
		AntiBot.report(reporter(guid), "Someone, botting", now + guid % 60)
	end
	AntiBot.report(reporter(999), "Someone, botting", now + 120)
	local exhaust
	for i = 1, 30 do
		local name, value = debug.getupvalue(AntiBot.report, i)
		if name == "reportExhaust" then
			exhaust = value
		end
	end
	check(exhaust ~= nil and count(exhaust) == 1, "[bounded] !report's wait table keeps only the last 2 seconds' reporters (" .. count(exhaust) .. ")")
	local ok, answer = AntiBot.report(reporter(999), "Someone, botting", now + 121)
	check(ok == false and answer == "Please wait a moment before the next report.", "the 2-second wait still holds (" .. tostring(answer) .. ")")
end

do -- [bounded] the stack hint: 200 stacked players get a hint, then one more 5 minutes later: the table keeps one entry
	local clock = 1760000000
	os.time = function()
		return clock
	end
	local function stacked(guid)
		local tile = {
			getCreatureCount = function()
				return 2
			end,
			getBottomCreature = function()
				return {
					getId = function()
						return -1
					end,
					getPlayer = function()
						return nil
					end,
				}
			end,
			hasFlag = function()
				return false
			end,
		}
		return {
			getGuid = function()
				return guid
			end,
			getId = function()
				return guid
			end,
			getTile = function()
				return tile
			end,
			getGroup = function()
				return {
					getAccess = function()
						return false
					end,
				}
			end,
			sendTextMessage = function() end,
		}
	end
	for guid = 1, 200 do
		TibiaOTStackHint.check(stacked(guid))
	end
	clock = clock + TibiaOTStackHint.every
	local told = TibiaOTStackHint.check(stacked(999))
	check(told and count(TibiaOTStackHint.last) == 1, "[bounded] the stack hint's table keeps only the last 5 minutes' players (" .. count(TibiaOTStackHint.last) .. ")")
	check(TibiaOTStackHint.check(stacked(999)) == false, "a second hint within 5 minutes still waits")
end

print("DONE")
