-- The quality backlog chat (2026-10-15, part B; finding (121), lesson L70): a quest's login event must let the login
-- through when its library is missing or throws (a Lua error in any login event refuses the login,
-- CreatureEvents::playerLogin). Outside the server, with LuaJIT and stubs. Run by qb_login_guards.php:
--   luajit qb_login_guards.lua <almanac_places.lua> <the_way_of_the_monk/login.lua>
local almanacFile, monkFile = assert(arg[1]), assert(arg[2])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

local logs = {}
logger = {
	info = function() end,
	warn = function() end,
	error = function(fmt, ...)
		logs[#logs + 1] = fmt
	end,
}
RETURNVALUE_NOTPOSSIBLE = 1

local registered = {}
local function eventClass()
	return function(name)
		local object = { name = name }
		local meta = {}
		meta.__index = function(_, key)
			return function()
				return true
			end
		end
		setmetatable(object, meta)
		object.register = function(self)
			if self.name then
				registered[self.name] = self
			end
			return true
		end
		return object
	end
end
GlobalEvent = eventClass()
EventCallback = eventClass()
MoveEvent = eventClass()
CreatureEvent = eventClass()

local player = {
	getName = function()
		return "Login Tester"
	end,
}

-- the login event as Canary runs it: an error inside it refuses the login
local function login(eventName)
	local event = registered[eventName]
	if not event or type(event.onLogin) ~= "function" then
		return false, "no login event " .. eventName
	end
	local ok, result = pcall(event.onLogin, player)
	return ok and result == true, ok and tostring(result) or result
end

local cases = {
	{
		file = almanacFile,
		event = "AlmanacWingLogin",
		global = "Almanac",
		fn = "onLoginPlace",
		library = function()
			return { AID = { MIRROR = 1, SEAL = 2, DOOR = 3 }, WAYS = {}, missing = {} }
		end,
	},
	{ file = monkFile, event = "TheWayOfTheMonkLogin", global = "TheWayOfTheMonk", fn = "onLogin", library = function()
		return {}
	end },
}

for _, c in ipairs(cases) do
	-- its library working
	local calls = 0
	local lib = c.library()
	lib[c.fn] = function(p)
		calls = calls + (p == player and 1 or 0)
	end
	_G[c.global] = lib
	registered = {}
	dofile(c.file)
	local ok = login(c.event)
	check(ok and calls == 1, c.event .. ": with its library the login goes through and calls " .. c.global .. "." .. c.fn .. " once")

	-- its library throwing: the login still goes through, one error line, the second error not logged again
	lib[c.fn] = function()
		error("a broken library")
	end
	logs = {}
	local first, why = login(c.event)
	local second = login(c.event)
	check(first and second, "[throws] " .. c.event .. ": a library that throws refuses no login (" .. tostring(why) .. ")")
	check(#logs == 1, "[throws] " .. c.event .. ": its first error is logged once (" .. #logs .. " line(s))")

	-- its function gone, then its whole library gone (a library that failed to load)
	lib[c.fn] = nil
	local noFn, whyFn = login(c.event)
	check(noFn, "[missing] " .. c.event .. ": without " .. c.global .. "." .. c.fn .. " the login goes through (" .. tostring(whyFn) .. ")")
	_G[c.global] = nil
	local noLib, whyLib = login(c.event)
	check(noLib, "[missing] " .. c.event .. ": without " .. c.global .. " the login goes through (" .. tostring(whyLib) .. ")")
end
print("DONE")
