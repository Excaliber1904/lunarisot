-- The second quality backlog chat (2026-10-15, part C3; finding (8) of "Findings (the quality backlog chat,
-- 2026-10-15)"): Soul War's Ebb and Flow keeps the pools' pending changes through a save (the hourly one, Canary's
-- saveServer: GlobalEvents::save) and drops them when the server shuts down (GlobalEvents::shutdown). Upstream's onSave
-- cancelled them at every save. Outside the server, with LuaJIT and stubs. Run by qb2_soulwar_save.php:
--   luajit qb2_soulwar_save.lua <soul_war/globalevent-ebb_and_flow_change_maps.lua>
-- A check whose text starts with "[fault]" fails on the file before the fix.
local file = assert(arg[1])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

-- every capitalised global the file reads and this test does not set: an object that answers anything with itself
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

local events = {} -- name -> the GlobalEvent object
GlobalEvent = function(name)
	local object = { name = name }
	function object:interval() end
	function object:register()
		events[self.name] = self
	end
	return object
end
EventCallback = function()
	return setmetatable({}, { __index = function()
		return function() end
	end })
end
local stopped = {}
function stopEvent(id)
	stopped[#stopped + 1] = id
end
function addEvent()
	return 1
end
SoulWarQuest = { ebbAndFlow = setmetatable({ intervalChangeMap = 30, mapsPath = {} }, { __index = function()
	return anything
end }) }

dofile(file)
local cleanup = events["EbbFlowCleanupOnSave"]
check(cleanup ~= nil, "the file registers its clean-up event, by its old name")

-- three pool changes pending (each pool's way back, 40 s after it grew)
SoulWarQuest.ebbAndFlow.pendingEvents = { 11, 12, 13 }
stopped = {}
-- a save: Canary calls the onSave of every event that has one
if cleanup and type(rawget(cleanup, "onSave")) == "function" then
	cleanup.onSave()
end
check(#stopped == 0 and #SoulWarQuest.ebbAndFlow.pendingEvents == 3, "[fault] the hourly save keeps the pools' pending changes (" .. #stopped .. " stopped)")
-- the shutdown: its save first, then onShutdown (Game::setGameState, GAME_STATE_SHUTDOWN)
stopped = {}
SoulWarQuest.ebbAndFlow.pendingEvents = { 11, 12, 13 }
if cleanup and type(rawget(cleanup, "onSave")) == "function" then
	cleanup.onSave()
end
if cleanup and type(rawget(cleanup, "onShutdown")) == "function" then
	cleanup.onShutdown()
end
check(#stopped == 3 and #SoulWarQuest.ebbAndFlow.pendingEvents == 0, "the shutdown drops the pools' pending changes (" .. #stopped .. " stopped)")
check(cleanup and type(rawget(cleanup, "onShutdown")) == "function" and rawget(cleanup, "onSave") == nil, "[fault] the clean-up is a shutdown event, no longer a save event")
print("DONE")
