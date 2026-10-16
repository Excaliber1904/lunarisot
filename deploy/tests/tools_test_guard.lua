-- /test's class guard (server/data/scripts/talkactions/god/tibiaot_test.lua) without a server (quest lane 1, P0-H1,
-- 2026-10-14; lesson L06 seen again: a test's put-back ran twice and took Player.getLevel off server 1). LuaJIT with
-- stand-ins: the talkaction loaded, seven tests run through /test: one takes a method off (a FAIL, put back at once); one
-- leaves a stub and a method of its own (noted, put back 10 minutes later with an error in the log); a hand-over over two
-- tests (a raw method and an inherited one, put back by the second: nothing to note, no error later); a hot-loaded fixed
-- "datapack" script (kept); a test that puts its stub back. And global names a test rebinds itself (R1, 2026-10-15;
-- finding (2) of the quality gate chat): a global function taken off (a FAIL, put back at once); addEvent and Creature
-- rebound and left (noted, the next test still runs, put back 10 minutes later with an error); a test that stops on a
-- Lua error with addEvent rebound (put back at once); a global helper a test defines again at each run (not watched).
--   luajit tools_test_guard.lua <tibiaot_test.lua> <datapack folder>   (TIBIAOT_TEST_DIR = the folder with the tests)
-- Run by deploy/tests/tools_test_guard.php, which writes the tests and the datapack script. The first line stops it
-- before any stand-in replaces a global, should it be started by /test on a server (no `arg` there).
assert(arg and arg[1] and arg[2], "usage: luajit tools_test_guard.lua <tibiaot_test.lua> <datapack folder>")
local runnerPath = arg[1]
local events, late = {}, {}
function addEvent(fn, ms, ...)
	-- the guard's 10 minutes wait until fireLate(); the queue's own short timers run at once
	table.insert(ms >= 60000 and late or events, { fn = fn, args = { ... } })
	return 1
end
local lines, errors = {}, {}
local function fmt(text, ...)
	local args = { ... }
	local i = 0
	return (text:gsub("{}", function()
		i = i + 1
		return tostring(args[i])
	end))
end
logger = {
	info = function(text, ...)
		lines[#lines + 1] = fmt(text, ...)
	end,
	error = function(text, ...)
		errors[#errors + 1] = fmt(text, ...)
	end,
}
MESSAGE_ADMINISTRATOR = 1
local realLevel = function()
	return 48
end
local realCancel = function()
	return "original"
end
local creatureSay = function()
	return "creature say"
end
Creature = { say = creatureSay }
Player = setmetatable({}, {
	__index = Creature,
	__call = function(_, id)
		return setmetatable({ id = id }, { __index = Player })
	end,
})
rawset(Player, "getLevel", realLevel)
rawset(Player, "sendCancelMessage", realCancel)
rawset(Player, "getId", function(self)
	return self.id
end)
rawset(Player, "sendTextMessage", function() end)
local realCombat = function()
	return "combat"
end
doTargetCombatHealth = realCombat
local realAddEvent, realCreature = addEvent, Creature
function string.trim(s)
	return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end
local talk
function TalkAction(words)
	talk = { words = words }
	return setmetatable(talk, {
		__index = function()
			return function() end
		end,
	})
end
GUARD_PACK = arg[2]
dofile(runnerPath)
local god = Player(1)

local function run(name)
	lines = {}
	talk.onSay(god, "/test", name)
	while #events > 0 do
		local e = table.remove(events, 1)
		e.fn(unpack(e.args))
	end
	return table.concat(lines, "\n")
end

local function fireLate()
	errors = {}
	while #late > 0 do
		local e = table.remove(late, 1)
		e.fn(unpack(e.args))
	end
	return table.concat(errors, "\n")
end

local passed, failed = 0, 0
local function check(cond, text, out)
	print((cond and "PASS " or "FAIL ") .. text)
	if cond then
		passed = passed + 1
	else
		failed = failed + 1
		print(out)
	end
end

local out = run("g_removed")
check(out:find("FAIL the test took these off, now put back (L06): Player.getLevel", 1, true) and out:find("DONE 1 passed, 1 failed", 1, true), "a method taken off fails the test", out)
check(rawget(Player, "getLevel") == realLevel, "the method is back at once", out)

out = run("g_leftstub")
check(out:find("NOTE left in place: Player.getLevel, Player.testOnlyHelper", 1, true) and out:find("DONE 1 passed, 0 failed", 1, true), "a stub left in place is noted (a hand-over is allowed)", out)
check(rawget(Player, "getLevel") ~= realLevel and rawget(Player, "testOnlyHelper") ~= nil, "the stub stays for the next test", out)
local err = fireLate()
check(rawget(Player, "getLevel") == realLevel and rawget(Player, "testOnlyHelper") == nil, "10 minutes later the stub is put back and the test's own method is gone", err)
check(err:find("Player.getLevel left in place by test g_leftstub was put back after 10 minutes (L06)", 1, true) and err:find("Player.testOnlyHelper", 1, true), "with an error in the log naming the test", err)

out = run("g_handover_a")
check(out:find("NOTE left in place: Player.say, Player.sendCancelMessage", 1, true) and out:find("DONE 1 passed, 0 failed", 1, true), "a hand-over's first test: noted", out)
out = run("g_handover_b")
check(out:find("DONE 1 passed, 0 failed", 1, true) and not out:find("NOTE", 1, true) and not out:find("took these off", 1, true), "its second test puts both back (say inherited again): nothing to note", out)
check(rawget(Player, "say") == nil and Player.say == creatureSay and rawget(Player, "sendCancelMessage") == realCancel, "both originals back", out)
err = fireLate()
check(err == "" and rawget(Player, "say") == nil and rawget(Player, "sendCancelMessage") == realCancel, "10 minutes later nothing is touched and nothing logged", err)

out = run("g_hotload")
check(out:find("DONE 1 passed, 0 failed", 1, true) and not out:find("NOTE", 1, true), "a hot-loaded datapack script passes", out)
check(Player.sendCancelMessage() == "fixed" and Player.getVocationName() == "Knight", "the hot-loaded methods stay", out)
out = run("g_clean")
check(out:find("DONE 1 passed, 0 failed", 1, true) and not out:find("NOTE", 1, true), "a test that puts its stub back passes", out)
check(fireLate() == "", "no late put-back for them")

-- (R1, 2026-10-15) global names a test rebinds itself
out = run("g_global_removed")
check(out:find("FAIL the test took these off, now put back (L06): doTargetCombatHealth", 1, true) and out:find("DONE 1 passed, 1 failed", 1, true), "a global function taken off fails the test", out)
check(doTargetCombatHealth == realCombat, "the global is back at once", out)
out = run("g_global_left")
check(out:find("NOTE left in place: Creature, addEvent", 1, true) and out:find("DONE 1 passed, 0 failed", 1, true), "globals rebound and left are noted (a hand-over is allowed)", out)
check(addEvent ~= realAddEvent and Creature ~= realCreature, "the stand-ins stay for the next test", out)
out = run("g_clean")
check(out:find("DONE 1 passed, 0 failed", 1, true), "the next test runs while addEvent is a stand-in", out)
err = fireLate()
check(addEvent == realAddEvent and Creature == realCreature, "10 minutes later both globals are put back", err)
check(err:find("addEvent left in place by test g_global_left was put back after 10 minutes (L06)", 1, true) and err:find("Creature left in place", 1, true), "with an error in the log naming the test", err)
out = run("g_global_crash")
check(out:find("FAIL Lua error in the test", 1, true) and out:find("NOTE put back at once, the test stopped on a Lua error (L06): addEvent", 1, true), "a test that stops on a Lua error hands nothing over", out)
check(addEvent == realAddEvent, "addEvent is back at once", out)
check(fireLate() == "", "and nothing is left for later")
out = run("g_global_helper")
local helper = GUARD_TEST_HELPER
out = out .. "\n" .. run("g_global_helper")
check(not out:find("NOTE", 1, true) and select(2, out:gsub("DONE 1 passed, 0 failed", "")) == 2, "a global helper a test defines again at each run is not watched", out)
check(GUARD_TEST_HELPER ~= nil and GUARD_TEST_HELPER ~= helper and fireLate() == "", "it stays as the last run made it, with nothing logged later")
print(("tools_test_guard: %d passed, %d failed"):format(passed, failed))
os.exit(failed == 0 and 0 or 1)
