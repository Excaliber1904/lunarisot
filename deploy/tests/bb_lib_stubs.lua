-- bb_lib's stub helper (BBT.stub, BBT.unstub, BBT.unstubAll, BBT.stubTimer, BBT.listen) without a server (quest lane 1,
-- P0-H1, 2026-10-14; lesson L06 seen again: bb1_recruitment's put-back ran twice and took Player.getLevel off server 1).
-- LuaJIT with stand-ins: the original comes back once, a second put-back does nothing, a re-dofile'd copy keeps the true
-- original, an inherited method gets its inheritance back, an older run's timer leaves a newer run's stubs alone.
--   luajit bb_lib_stubs.lua <bb_lib.lua>   (run by deploy/tests/tools_test_guard.php)
-- The first line stops it before any stand-in replaces a global, should it be started by /test on a server (no `arg`).
local path = assert(arg and arg[1], "usage: luajit bb_lib_stubs.lua <bb_lib.lua>")
local timers = {}
function addEvent(fn, ms, ...)
	timers[#timers + 1] = { fn = fn, args = { ... } }
	return #timers
end
Storage = { Quest = { U9_60 = { BigfootsBurden = { QuestLine = 1 } } } }
local Creature = {
	say = function()
		return "creature say"
	end,
}
Player = setmetatable({}, { __index = Creature })
local realLevel = function()
	return 48
end
local realMark = function()
	return "mark"
end
local realText = function()
	return "text"
end
rawset(Player, "getLevel", realLevel)
rawset(Player, "addMapMark", realMark)
rawset(Player, "sendTextMessage", realText)
local me = {
	getId = function()
		return 7
	end,
}
local other = {
	getId = function()
		return 8
	end,
}
local failed, passed = 0, 0
local function check(cond, text)
	print((cond and "PASS " or "FAIL ") .. text)
	if cond then
		passed = passed + 1
	else
		failed = failed + 1
	end
end

local BBT = dofile(path)
-- bb1's pattern: a stub, a put-back in a step, a second put-back in its finish
BBT.stub("getLevel", function(real)
	return function(self, ...)
		if self:getId() == 7 then
			return 80
		end
		return real(self, ...)
	end
end)
check(Player.getLevel(me) == 80 and Player.getLevel(other) == 48, "the stub fakes the bot only")
BBT.unstub("getLevel")
check(rawget(Player, "getLevel") == realLevel, "put back")
BBT.unstub("getLevel")
check(rawget(Player, "getLevel") == realLevel, "a second put-back leaves the original (the old one took it off)")
BBT.unstubAll()
check(rawget(Player, "getLevel") == realLevel, "unstubAll with nothing stubbed leaves the original")

-- two stubs before the put-back: the second wraps the real method
BBT.stub("getLevel", function(real)
	return function()
		return 80
	end
end)
BBT.stub("getLevel", function(real)
	return function()
		return real() + 1
	end
end)
check(Player.getLevel(me) == 49, "a second stub wraps the real method, not the first stub")
-- a run that stopped before its put-back, then the next run's copy of the module
local BBT2 = dofile(path)
BBT2.stub("getLevel", function(real)
	return function()
		return 81
	end
end)
BBT2.unstub("getLevel")
check(rawget(Player, "getLevel") == realLevel, "a re-dofile'd copy puts the true original back")

-- an inherited method (say, from Creature): nil goes back and the inheritance returns
BBT.listen(me)
check(rawget(Player, "say") ~= nil and rawget(Player, "sendTextMessage") ~= realText, "listening wraps say and sendTextMessage")
Player.say(me, "hello")
check(#BBT.heard == 1 and BBT.heard[1].text == "hello", "the bot's say is heard")
BBT.unlisten()
BBT.unlisten()
check(rawget(Player, "say") == nil and Player.say == Creature.say and rawget(Player, "sendTextMessage") == realText, "say inherited again, sendTextMessage the original")

-- the safety timers: run 1's must not take run 2's stubs
BBT.stubTimer(1000)
local run1 = timers[#timers]
BBT.stubTimer(1000)
local run2 = timers[#timers]
BBT.stub("addMapMark", function(real)
	return function()
		return "stub"
	end
end)
run1.fn(unpack(run1.args))
check(Player.addMapMark() == "stub", "an older run's timer leaves the newer run's stub")
run2.fn(unpack(run2.args))
check(rawget(Player, "addMapMark") == realMark, "the run's own timer puts it back")
print(("bb_lib_stubs: %d passed, %d failed"):format(passed, failed))
os.exit(failed == 0 and 0 or 1)
