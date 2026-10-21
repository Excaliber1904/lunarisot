-- The quality backlog chat (2026-10-15, part C2; the quality review's (1c), lesson L01): Who is Online keeps a character
-- that logs out and in again quickly. Canary runs db.asyncQuery's statements in no order (databasetasks.cpp); this
-- stand-in runs the queued statements newest first, the worst order. Outside the server, with LuaJIT and stubs. Run by
-- qb_players_online.php:
--   luajit qb_players_online.lua <tibiaot_players_online.lua>
local file = assert(arg[1])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

local online -- the stand-in players_online table: guid -> true
local pending -- statements db.asyncQuery queued, with their callbacks

local function apply(q)
	local guid = q:match("^INSERT IGNORE INTO `players_online` %(`player_id`%) VALUES %((%d+)%)$")
	if guid then
		online[tonumber(guid)] = true
		return true
	end
	guid = q:match("^DELETE FROM `players_online` WHERE `player_id` = (%d+)$")
	if guid then
		online[tonumber(guid)] = nil
		return true
	end
	error("the stand-in database does not know: " .. q)
end

db = {
	asyncQuery = function(q, callback)
		pending[#pending + 1] = { q = q, callback = callback }
	end,
}

local function drainNewestFirst()
	while #pending > 0 do
		local task = table.remove(pending)
		local ok = apply(task.q)
		if task.callback then
			task.callback(ok)
		end
	end
end

local events = {}
CreatureEvent = function(name)
	local object = { name = name }
	function object:register()
		events[name] = self
		return true
	end
	return object
end

local function player(guid)
	return {
		getGuid = function()
			return guid
		end,
		registerEvent = function() end,
	}
end

dofile(file)
local login, logout, death = events.TibiaOTPlayersOnlineLogin, events.TibiaOTPlayersOnlineLogout, events.TibiaOTPlayersOnlineDeath

do -- a login: on the list
	online, pending = {}, {}
	login.onLogin(player(7))
	drainNewestFirst()
	check(online[7] == true, "a login puts the character on the list")
end

do -- a logout: off the list
	online, pending = { [7] = true }, {}
	logout.onLogout(player(7))
	drainNewestFirst()
	check(online[7] == nil, "a logout takes the character off the list")
end

do -- [order] online, a quick logout and login again: still on the list
	online, pending = { [7] = true }, {}
	logout.onLogout(player(7))
	login.onLogin(player(7))
	drainNewestFirst()
	check(online[7] == true, "[order] a quick relog, statements run newest first: the character is still on the list")
end

do -- [order] a death and the login after it
	online, pending = { [8] = true }, {}
	-- (the website stability 2 chat, 2026-10-21: a death takes no one off the list since D119's change, and the file has
	-- no death event any more; ws2_players_online_death.lua checks that)
	if death then
		death.onDeath(player(8))
	end
	login.onLogin(player(8))
	drainNewestFirst()
	check(online[8] == true, "[order] a death and a login right after it: the character is on the list")
end

do -- two characters at once do not wait for each other; and the order of each holds
	online, pending = { [9] = true }, {}
	logout.onLogout(player(9))
	login.onLogin(player(10))
	check(#pending == 2, "two characters' statements are both under way at once (" .. #pending .. ")")
	login.onLogin(player(9))
	drainNewestFirst()
	check(online[9] == true and online[10] == true, "[order] and each character's own order holds")
end

print("DONE")
