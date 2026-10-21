-- The website stability 2 chat (2026-10-21; the owner's choice of that day, D119): a death leaves the character on
-- `players_online`. The website's guild deletion reads the table as "a member is online" (D119); a death took the
-- character off it while the character was still connected, came back by a respawn with no login event, and its guild
-- stayed in the game's memory with the bank the game saves later. Outside the server, with LuaJIT and stubs: the events
-- the file registers are run as Canary runs them (a death runs the death events registered on the player at login).
-- Run by ws2_players_online_death.php:
--   luajit ws2_players_online_death.lua <tibiaot_players_online.lua>
local file = assert(arg[1])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

local online, pending = {}, {}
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
local function drain()
	while #pending > 0 do
		local task = table.remove(pending, 1)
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
	local registered = {}
	return {
		getGuid = function()
			return guid
		end,
		registerEvent = function(_, name)
			registered[#registered + 1] = name
		end,
		-- what Canary runs at a death: every death event registered on this player
		die = function(self)
			for _, name in ipairs(registered) do
				local event = events[name]
				if event and event.onDeath then
					event.onDeath(self, nil, nil, nil, false, false)
				end
			end
		end,
	}
end

dofile(file)
local login, logout = events.TibiaOTPlayersOnlineLogin, events.TibiaOTPlayersOnlineLogout

do
	local p = player(21)
	login.onLogin(p)
	drain()
	check(online[21] == true, "a login puts the character on the list")
	p:die()
	drain()
	check(online[21] == true, "[death] a death leaves the character on the list: still connected, its guild still in the game")
	-- the respawn runs no login event; the character stays on the list until its logout
	logout.onLogout(p)
	drain()
	check(online[21] == nil, "its logout after the respawn takes it off")
end

do
	local p = player(22)
	login.onLogin(p)
	drain()
	p:die()
	login.onLogin(p) -- a relog after a death
	drain()
	check(online[22] == true, "a death and a relog: on the list")
end

print("DONE")
