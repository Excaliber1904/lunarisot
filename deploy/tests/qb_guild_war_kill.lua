-- The quality backlog chat (2026-10-15, part D2; the quality review's (7), lessons L18 and L01): a guild war kill is
-- recorded and scored. death.lua's guild war block (from its first guild war function to `local playerDeath`) runs
-- outside the server, with LuaJIT and a stand-in database: before the fix handleGuildWar called its helpers while they
-- were still nil globals. Run by qb_guild_war_kill.php:
--   luajit qb_guild_war_kill.lua <data/scripts/creaturescripts/player/death.lua>
local file = assert(arg[1])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

local handle = assert(io.open(file, "r"))
local src = handle:read("*a")
handle:close()
local from = src:find("\n%-%- %(the quality backlog chat, 2026%-10%-15; the quality review's %(7%)") or src:find("\nlocal function handleGuildWar%(")
local to = src:find("\nlocal playerDeath = CreatureEvent")
if not check(from ~= nil and to ~= nil, "the guild war block is in the file") then
	print("DONE")
	return
end
local chunk = assert(loadstring("local hasDeathRecord = ...\n" .. src:sub(from, to) .. "\nreturn handleGuildWar"))

local statements, kills, broadcasts, channel = {}, 0, {}, 0
local fragsLimit = 3
db = {
	query = function(q)
		statements[#statements + 1] = q
		if q:find("^INSERT INTO `guildwar_kills`") then
			kills = kills + 1
		end
		return true
	end,
	asyncQuery = function(q)
		statements[#statements + 1] = q
		-- (an async write lands later: not counted before the score is read)
		return true
	end,
	storeQuery = function(q)
		if q:find("SELECT `id` FROM `guild_wars`", 1, true) then
			return 1
		end
		if q:find("`frags_limit`", 1, true) then
			return 2
		end
		return false
	end,
	escapeString = function(s)
		return "'" .. s:gsub("'", "''") .. "'"
	end,
}
Result = {
	getNumber = function(id, column)
		if id == 1 then
			return 5
		end
		if column == "guild1_kills" then
			return kills
		end
		if column == "guild2_kills" then
			return 0
		end
		return fragsLimit
	end,
	free = function() end,
}
Game = {
	broadcastMessage = function(text)
		broadcasts[#broadcasts + 1] = text
	end,
}
TALKTYPE_CHANNEL_R1, CHANNEL_GUILD = 1, 2

local function guild(id, name)
	return {
		getId = function()
			return id
		end,
		getName = function()
			return name
		end,
		getMembersOnline = function()
			return {
				{
					sendChannelMessage = function()
						channel = channel + 1
					end,
				},
			}
		end,
	}
end
local function player(name, g)
	return {
		getName = function()
			return name
		end,
		getGuild = function()
			return g
		end,
		isPlayer = function()
			return true
		end,
		getGuid = function()
			return 1
		end,
	}
end

local handleGuildWar = chunk(function()
	return true
end)
local red, blue = guild(1, "Red"), guild(2, "Blue")
local killer, victim = player("O'Neil", red), player("Sam", blue)

local ok, err = pcall(handleGuildWar, victim, killer, killer, "O'Neil", "O'Neil")
check(ok, "[war kill] a guild war kill runs without an error (" .. tostring(err) .. ")")
local insert
for _, q in ipairs(statements) do
	if q:find("INSERT INTO `guildwar_kills`", 1, true) then
		insert = q
	end
end
check(insert ~= nil and insert:find("VALUES ('O''Neil', 'Sam', 1, 2, ", 1, true) ~= nil, "[war kill] the kill's row names both, each quoted once (" .. tostring(insert) .. ")")
check(kills == 1 and channel == 2, "[war kill] the row is written before the score is read (the count sees it), both guilds told the score (" .. kills .. " kill(s), " .. channel .. " message(s))")
for _ = 1, 2 do
	pcall(handleGuildWar, victim, killer, killer, "O'Neil", "O'Neil")
end
check(#broadcasts == 1 and broadcasts[1] == "Red has just won the war against Blue.", "[war kill] the third kill reaches the frags limit: the war ends (" .. tostring(broadcasts[1]) .. ")")

print("DONE")
