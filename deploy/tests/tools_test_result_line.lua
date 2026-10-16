-- /test's result line for a test file that never runs (the quality gate chat, 2026-10-15; finding (125) of P0-G2): the
-- talkaction (server/data/scripts/talkactions/god/tibiaot_test.lua) loaded in LuaJIT with stand-ins, four test files
-- sent through /test: one with a syntax error, one that stops at its top level, one that returns no function, one good.
--   luajit tools_test_result_line.lua <tibiaot_test.lua>   (TIBIAOT_TEST_DIR = the folder with the four tests)
-- Run by deploy/tests/tools_test_result_line.php. The first line stops it before any stand-in replaces a global, should
-- it be started by /test on a server (no `arg` there).
assert(arg and arg[1], "usage: luajit tools_test_result_line.lua <tibiaot_test.lua>")
local events = {}
function addEvent(fn, ms, ...)
	events[#events + 1] = { fn = fn, args = { ... } }
	return #events
end
local function fmt(text, ...)
	local args, i = { ... }, 0
	return (text:gsub("{}", function()
		i = i + 1
		return tostring(args[i])
	end))
end
logger = {
	info = function(text, ...) print("INFO " .. fmt(text, ...)) end,
	error = function(text, ...) print("ERROR " .. fmt(text, ...)) end,
	warn = function(text, ...) print("WARN " .. fmt(text, ...)) end,
}
MESSAGE_ADMINISTRATOR = 1
Player = setmetatable({}, {
	__call = function(_, id)
		return setmetatable({ id = id }, { __index = Player })
	end,
})
rawset(Player, "getId", function(self) return self.id end)
rawset(Player, "sendTextMessage", function(_, _, text) print("GOD " .. tostring(text)) end)
function string.trim(s)
	return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end
local talk
function TalkAction(words)
	talk = { words = words }
	return setmetatable(talk, { __index = function() return function() end end })
end
dofile(arg[1])
assert(talk and talk.onSay, "the talkaction did not register (TIBIAOT_TEST_DIR?)")
local god = Player(1)
for _, name in ipairs({ "qgr_syntax", "qgr_top_error", "qgr_no_function", "qgr_good" }) do
	talk.onSay(god, "/test", name)
	-- the queue's own timers (the next test's start)
	while #events > 0 do
		local e = table.remove(events, 1)
		e.fn(unpack(e.args))
	end
end
print("RAN")
