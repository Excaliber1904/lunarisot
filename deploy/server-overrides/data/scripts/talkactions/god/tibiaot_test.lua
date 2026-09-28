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

local function newTest(player, name)
	local t = { name = name, playerId = player:getId(), passed = 0, failed = 0, finished = false }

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
		t.log(string.format("DONE %d passed, %d failed", t.passed, t.failed))
		current = nil
		addEvent(startNext, 1000)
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
	local chunk, err = loadfile(testDir .. "/" .. name .. ".lua")
	if not chunk then
		player:sendTextMessage(MESSAGE_ADMINISTRATOR, "Cannot load the test: " .. tostring(err))
		logger.error("[test {}] cannot load: {}", name, tostring(err))
		return true
	end
	local ok, fn = pcall(chunk)
	if not ok or type(fn) ~= "function" then
		player:sendTextMessage(MESSAGE_ADMINISTRATOR, "The test file must return function(t): " .. tostring(fn))
		return true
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
