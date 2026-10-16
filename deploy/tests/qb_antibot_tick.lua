-- The quality backlog chat (2026-10-15, part C4; the quality review's (8)): the anti-bot minute's pass goes on past a
-- character whose part throws, and a group whose party has no leader for a moment raises its flag without an error.
-- Outside the server, with LuaJIT and stubs. Run by qb_antibot_tick.php:
--   luajit qb_antibot_tick.lua <data/libs/systems/anti_bot.lua>
local file = assert(arg[1])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

local errors, inserts = 0, {}
db = {
	query = function(q)
		if q:find("^INSERT INTO `lunaris_bot_flags`") then
			inserts[#inserts + 1] = q
		end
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
	convertIpToString = function(ip)
		return tostring(ip)
	end,
}
MESSAGE_ADMINISTRATOR = 1

local function newPlayer(guid, opts)
	opts = opts or {}
	local p = {}
	function p:getGroup()
		if opts.broken then
			error("a broken character")
		end
		return {
			getAccess = function()
				return false
			end,
		}
	end
	function p:getGuid()
		return guid
	end
	function p:getId()
		return 0x10000000 + guid
	end
	function p:getIp()
		return opts.ip or 0
	end
	function p:getExperience()
		return 1000
	end
	function p:getName()
		return "Player " .. guid
	end
	function p:getLevel()
		return 50
	end
	function p:getPosition()
		return { x = 100, y = 100, z = 7 }
	end
	function p:getVocation()
		return {
			getName = function()
				return "Knight"
			end,
		}
	end
	function p:getParty()
		return opts.party
	end
	return p
end

dofile(file)

do -- [one bad character] the first character's part throws: the others are still looked at, one error line
	local seen = {}
	AntiBot.observe = function(entry)
		seen[#seen + 1] = entry.guid
	end
	players = { newPlayer(1, { broken = true }), newPlayer(2), newPlayer(3) }
	errors = 0
	local ok = pcall(AntiBot.tick, 1760000000)
	check(ok and #seen == 2 and seen[1] == 2 and seen[2] == 3 and errors == 1, "[one bad character] the minute's pass goes on past a character that throws (" .. #seen .. " looked at, " .. errors .. " error line)")
	pcall(AntiBot.tick, 1760000060)
	check(errors == 1, "[one bad character] its error is logged once a start, not every minute (" .. errors .. ")")
end

do -- [no leader] three characters of one IP hunting together, their party between leaders: the flag is raised
	local party = {
		getLeader = function()
			return nil
		end,
	}
	local list = {}
	for guid = 11, 13 do
		list[#list + 1] = { guid = guid, player = newPlayer(guid, { party = party, ip = 77 }) }
	end
	inserts = {}
	local now = 1760000000
	local ok1 = pcall(AntiBot.watchIps, { [77] = list }, now)
	local ok2, err = pcall(AntiBot.watchIps, { [77] = list }, now + AntiBot.settings.sharedIpMinutes * 60)
	check(ok1 and ok2 and #inserts == 1, "[no leader] a party without a leader for a moment: the multiclient flag is raised, no error (" .. tostring(err) .. ")")
end

print("DONE")
