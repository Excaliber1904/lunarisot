-- The quality backlog chat (2026-10-15, part D3; the quality review's (10)): /playericon's timers keep the GM's id, not
-- the Player object (a Player kept across addEvent is used after the GM logged out). Outside the server, with LuaJIT and
-- stubs: a player object used after its logout raises an error, as a freed creature's would. Run by qb_icon_timers.php:
--   luajit qb_icon_timers.lua <data/scripts/talkactions/god/icons_functions.lua>
local file = assert(arg[1])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

-- Canary's other globals the file uses at load (constants, Condition, TalkAction's neighbours): any capitalised global
-- not set below is an object that answers every index and call with itself
local anything = setmetatable({}, {})
getmetatable(anything).__index = function()
	return anything
end
getmetatable(anything).__call = function()
	return anything
end
setmetatable(_G, {
	__index = function(_, key)
		if type(key) == "string" and key:match("^[A-Z][%w_]*$") then
			return anything
		end
	end,
})
function string.split(s, sep)
	local out = {}
	for part in (s .. sep):gmatch("(.-)" .. sep:gsub("%p", "%%%0")) do
		out[#out + 1] = part
	end
	return out
end
function string.trim(s)
	return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local talkactions = {}
TalkAction = function(words)
	local object = { words = words }
	setmetatable(object, {
		__index = function(_, key)
			return function()
				return true
			end
		end,
	})
	object.register = function(self)
		talkactions[self.words] = self
	end
	return object
end

local events = {}
addEvent = function(fn, delay)
	events[#events + 1] = fn
end
local function drain()
	while #events > 0 do
		table.remove(events, 1)()
	end
end

local online = {}
-- (a table, as in Canary: the file adds methods to it; called, it finds an online player)
Player = setmetatable({}, {
	__call = function(_, id)
		return online[id]
	end,
})
local function newGm(id)
	local gm = { id = id, icons = {}, messages = 0, stale = false }
	local function guard(self)
		if self.stale then
			error("a Player used after its logout")
		end
	end
	function gm:getId()
		guard(self)
		return self.id
	end
	function gm:isPlayer()
		guard(self)
		return true
	end
	function gm:setIcon(key, category, icon, count)
		guard(self)
		self.icons[#self.icons + 1] = count
	end
	function gm:sendTextMessage()
		guard(self)
		self.messages = self.messages + 1
	end
	function gm:sendCancelMessage()
		guard(self)
	end
	return gm
end

dofile(file)
local action = talkactions["/playericon"]
if not check(action ~= nil, "the /playericon talkaction is there") then
	print("DONE")
	return
end

do -- the GM stays online: the icon counts down and is removed
	local gm = newGm(7)
	online[7] = gm
	events = {}
	action.onSay(gm, "/playericon", "5, 2, down")
	drain()
	check(table.concat(gm.icons, ",") == "2,1,0,0", "online: the icon counts 2, 1, 0 and is removed (" .. table.concat(gm.icons, ",") .. ")")
end

do -- [logout] the GM logs out during the countdown: the timers find no GM and stop, no error
	local gm = newGm(8)
	online[8] = gm
	events = {}
	action.onSay(gm, "/playericon", "5, 3, down")
	online[8] = nil
	gm.stale = true
	local ok, err = pcall(drain)
	check(ok, "[logout] the timers stop when the GM logged out, no use of the old Player (" .. tostring(err) .. ")")
end

print("DONE")
