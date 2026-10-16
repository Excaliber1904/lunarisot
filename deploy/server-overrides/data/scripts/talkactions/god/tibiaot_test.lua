-- TibiaOT: /test <name> - runs a scripted in-server test (for checking datapack fixes as a god).
-- Off by default: it only exists when Canary is started with the environment variable TIBIAOT_TEST_DIR set to
-- the folder with the test files (deploy/tests in the TibiaOT repository). The live server never sets it.
--
-- A test file returns function(t). t.player is the god who ran it; t.check(condition, text) records a
-- PASS/FAIL line, t.log(text) a note, t.after(ms, fn) runs fn(t) later (the player is looked up again),
-- t.done() prints the summary. Every line goes to the server log as "[test <name>] ..." and to the god.

local testDir = os.getenv("TIBIAOT_TEST_DIR")
if not testDir or testDir == "" then
	return
end

-- tests run one after another (many wait for NPC answers or timers): the next starts when the previous is done
local queue, current = {}, nil
local startNext

-- LunarisOT (L06, seen again 2026-10-14): the engine's classes and the NPC library as each test found them. At t.done a
-- method that is gone fails the test and is put back at once: one test's put-back ran twice and took Player.getLevel off
-- server 1, and every login failed until a restart. A function a test file made (a stub, a wrapper) still in place is
-- noted and put back GUARD_HANDOVER_MS later, with an error in the log, unless a test puts it back first: a run of
-- several tests may hand one over on purpose (km6b_wine_setup's listener, ended by km6b_wine_check). A function from
-- the datapack (a test that hot-loads a fixed script) is kept.
local GUARD_HANDOVER_MS = 10 * 60 * 1000
local GUARDED = {
	"Player", "Creature", "Monster", "Npc", "Item", "Container", "Teleport", "Tile", "Position", "Game", "Party", "Guild",
	"House", "Town", "Vocation", "Group", "ItemType", "MonsterType", "NpcType", "Combat", "Condition", "Spell", "Zone",
	"NpcHandler", "KeywordHandler", "KeywordNode", "FocusModule", "StdModule", "math",
}

local function normPath(path)
	return tostring(path):gsub("\\", "/"):lower()
end
local testSource = "@" .. normPath(testDir)

-- was this function made by a test file (its source is in the tests folder)?
local function fromTest(value)
	if type(value) ~= "function" or not debug or not debug.getinfo then
		return false
	end
	local info = debug.getinfo(value, "S")
	return info ~= nil and normPath(info.source):sub(1, #testSource) == testSource
end

-- LunarisOT (R1, the beta readiness chat, 2026-10-15; finding (2) of the quality gate chat): the global names are guarded
-- too, for a test that rebinds one itself (`addEvent = ...`, `Creature = ...`, `Tile = ...`: q1027, q3022): a global that
-- held a function or a guarded class and is gone is put back at once, and a test-made function in the place of one that
-- was not is left like a class's stub. A global the game code empties (a table, a number) is its own business, and a new
-- global is not watched. A test that stopped on a Lua error hands nothing over: what it left goes back at once. The
-- harness schedules its own steps with the addEvent it found at load, never a test's stand-in.
local GUARDED_NAMES = {}
for _, name in ipairs(GUARDED) do
	GUARDED_NAMES[name] = true
end
local harnessAddEvent = addEvent

local function guardSnapshot()
	local snap = {}
	for _, name in ipairs(GUARDED) do
		local class = rawget(_G, name)
		if type(class) == "table" then
			local fields = {}
			for key, value in next, class do
				fields[key] = value
			end
			snap[#snap + 1] = { name = name, class = class, fields = fields }
		end
	end
	local globals = {}
	for key, value in next, _G do
		if type(value) == "function" or GUARDED_NAMES[key] then
			globals[key] = value
		end
	end
	snap.globals = globals
	return snap
end

-- what the test left changed: `removed` (methods gone, put back now: their names) and `left` (test-made functions still
-- in place: { class, key, value = the one before the test, now, name })
local function guardCheck(snap)
	local removed, left = {}, {}
	for key, value in next, snap.globals do
		local now = rawget(_G, key)
		if now ~= value then
			if now == nil and not fromTest(value) then
				rawset(_G, key, value)
				removed[#removed + 1] = tostring(key)
			elseif fromTest(now) and not fromTest(value) then -- (a test helper a later test file defines again is not watched)
				left[#left + 1] = { class = _G, key = key, value = value, now = now, name = tostring(key) }
			end
		end
	end
	for _, s in ipairs(snap) do
		local class = s.class
		for key, value in next, s.fields do
			local now = rawget(class, key)
			-- (a value that is not a function, e.g. a cache a datapack script clears, is the datapack's business; a test-made
			-- function the test took off is a hand-over ending: an inherited method's stub goes back to nil)
			if now ~= value then
				if now == nil and type(value) == "function" and not fromTest(value) then
					rawset(class, key, value)
					removed[#removed + 1] = s.name .. "." .. tostring(key)
				elseif fromTest(now) then
					left[#left + 1] = { class = class, key = key, value = value, now = now, name = s.name .. "." .. tostring(key) }
				end
			end
		end
		for key, now in next, class do
			if s.fields[key] == nil and fromTest(now) then
				left[#left + 1] = { class = class, key = key, value = nil, now = now, name = s.name .. "." .. tostring(key) }
			end
		end
	end
	table.sort(removed)
	table.sort(left, function(a, b)
		return a.name < b.name
	end)
	return removed, left
end

-- the hand-over's end: each function still the one the test left goes back to the one before it
local function guardHandoverEnd(testName, left)
	for _, entry in ipairs(left) do
		if rawget(entry.class, entry.key) == entry.now then
			rawset(entry.class, entry.key, entry.value)
			logger.error("[test guard] {} left in place by test {} was put back after {} minutes (L06)", entry.name, testName, GUARD_HANDOVER_MS / 60000)
		end
	end
end

local function guardNames(list)
	local names = {}
	for i, entry in ipairs(list) do
		names[i] = type(entry) == "table" and entry.name or entry
	end
	return table.concat(names, ", ")
end

local function newTest(player, name)
	local t = { name = name, playerId = player:getId(), passed = 0, failed = 0, finished = false }
	local guard = guardSnapshot()

	function t.log(text)
		local line = string.format("[test %s] %s", name, tostring(text))
		logger.info("{}", line)
		local p = Player(t.playerId)
		if p then
			p:sendTextMessage(MESSAGE_ADMINISTRATOR, line)
		end
	end

	function t.check(condition, text)
		if condition then
			t.passed = t.passed + 1
			t.log("PASS " .. text)
		else
			t.failed = t.failed + 1
			t.log("FAIL " .. text)
		end
		return condition
	end

	local function run(fn)
		t.player = Player(t.playerId)
		if not t.player then
			t.failed = t.failed + 1
			t.log("FAIL the god logged out during the test")
			return t.done()
		end
		local ok, err = pcall(fn, t)
		if not ok then
			t.failed = t.failed + 1
			t.crashed = true
			t.log("FAIL Lua error in the test: " .. tostring(err))
			t.done()
		end
	end

	function t.after(ms, fn)
		addEvent(run, ms, fn)
	end

	-- Talks to the NPC next to the god like a client does: the greeting in normal chat, the rest in the NPC
	-- channel, one line every `gap` ms (default 1500); then runs fn(t).
	function t.talk(lines, fn, gap)
		gap = gap or 1500
		for i, line in ipairs(lines) do
			t.after(gap * (i - 1), function(t)
				t.player:say(line, i == 1 and TALKTYPE_SAY or TALKTYPE_PRIVATE_PN)
			end)
		end
		t.after(gap * #lines + 1000, fn)
	end

	-- Loads a datapack script (path relative to the server folder) without registering anything: Action(),
	-- MoveEvent(), CreatureEvent(), GlobalEvent(), TalkAction(), EventCallback() and ZoneEvent() return plain tables, so the
	-- test can call the script's own handlers (e.g. captured[1].onUse(player, item, ...)) with real game objects.
	-- Returns the list of those tables in creation order; each has .kind and .calls (e.g. { "aid", 53821 }).
	function t.capture(path)
		local captured, saved = {}, {}
		for _, kind in ipairs({ "Action", "MoveEvent", "CreatureEvent", "GlobalEvent", "TalkAction", "EventCallback", "ZoneEvent" }) do
			saved[kind] = _G[kind]
			_G[kind] = function(...)
				local object = { kind = kind, args = { ... }, calls = {} }
				setmetatable(object, {
					__index = function(self, method)
						return function(_, ...)
							table.insert(self.calls, { method, ... })
							return true
						end
					end,
				})
				table.insert(captured, object)
				return object
			end
		end
		local ok, err = pcall(dofile, path)
		for kind, original in pairs(saved) do
			_G[kind] = original
		end
		if not ok then
			error(err, 2)
		end
		return captured
	end

	-- Loads an NPC script (path relative to the server folder) without creating an NPC type and returns the npcConfig
	-- it would register (name, shop list...). (Npc:getShopItem() returns nothing in v3.6.1.)
	function t.npcConfig(path)
		local realCreate, config = Game.createNpcType, nil
		Game.createNpcType = function(name)
			return setmetatable({ name = name }, {
				__index = function(_, method)
					return function(_, value)
						if method == "register" then
							config = value
						end
					end
				end,
			})
		end
		local ok, err = pcall(dofile, path)
		Game.createNpcType = realCreate
		if not ok then
			error(err, 2)
		end
		return config
	end

	function t.done()
		if t.finished then
			return
		end
		t.finished = true
		local ok, removed, left = pcall(guardCheck, guard)
		if not ok then
			t.check(false, "the class guard could not run: " .. tostring(removed))
		else
			if #removed > 0 then
				t.check(false, "the test took these off, now put back (L06): " .. guardNames(removed))
			end
			if #left > 0 and t.crashed then
				-- (a test that stopped on a Lua error hands nothing over: its stand-ins go back now)
				for _, entry in ipairs(left) do
					rawset(entry.class, entry.key, entry.value)
				end
				t.log("NOTE put back at once, the test stopped on a Lua error (L06): " .. guardNames(left))
			elseif #left > 0 then
				t.log(string.format("NOTE left in place: %s (a hand-over to a later test of the run is fine; put back in %d minutes unless a test does it first, L06)", guardNames(left), GUARD_HANDOVER_MS / 60000))
				harnessAddEvent(guardHandoverEnd, GUARD_HANDOVER_MS, name, left)
			end
		end
		t.log(string.format("DONE %d passed, %d failed", t.passed, t.failed))
		current = nil
		harnessAddEvent(startNext, 1000)
	end

	t.run = run
	return t
end

local test = TalkAction("/test")

function test.onSay(player, words, param)
	local name = param:trim()
	if not name:match("^[%w_%-]+$") then
		player:sendTextMessage(MESSAGE_ADMINISTRATOR, "Usage: /test <name> (a file <name>.lua in " .. testDir .. ")")
		return true
	end
	-- LunarisOT: a test file that cannot load, or stops at its top level, still leaves its result in the log, read by the
	-- runners like any run's: a FAIL line with the reason, then "DONE 0 passed, 1 failed" (the quality gate chat,
	-- 2026-10-15; finding (125) of P0-G2: only the god heard of it, and a runner showed NO RESULT)
	local function loadFailed(why)
		player:sendTextMessage(MESSAGE_ADMINISTRATOR, why)
		logger.error("[test {}] FAIL {}", name, why)
		logger.info("[test {}] DONE 0 passed, 1 failed", name)
		return true
	end
	local chunk, err = loadfile(testDir .. "/" .. name .. ".lua")
	if not chunk then
		return loadFailed("cannot load the test: " .. tostring(err))
	end
	local ok, fn = pcall(chunk)
	if not ok then
		return loadFailed("the test file stopped at its top level: " .. tostring(fn))
	end
	if type(fn) ~= "function" then
		return loadFailed("the test file must return function(t), not " .. type(fn))
	end
	queue[#queue + 1] = { playerId = player:getId(), name = name, fn = fn }
	if not current then
		startNext()
	end
	return true
end

startNext = function()
	if current then
		return
	end
	local nextTest = table.remove(queue, 1)
	local player = nextTest and Player(nextTest.playerId)
	if not player then
		return
	end
	current = newTest(player, nextTest.name)
	current.log("START")
	current.run(nextTest.fn)
end

test:separator(" ")
test:groupType("god")
test:register()
