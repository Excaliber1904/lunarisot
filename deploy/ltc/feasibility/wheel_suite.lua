-- Lunaris Client Wheel of Destiny suite, client side (test only, never shipped). Run by
-- deploy/ltc/feasibility/wheel-run.ps1 together with the server helper deploy/tests/p4_wheel_suite.lua (same seconds,
-- counted from entering the world). It logs in as "Wheel Tester" (credentials from a temporary creds.txt) and checks the
-- window's parts against what the server sent and did. Lines "[WHEEL] PASS/FAIL name: detail", then "[WHEEL] DONE".
LunarisWheelSuite = {}

local cfg, results = {}, {}
local loginAt, started = nil, false
local texts = {} -- the server's texts: { at, text, parsedBefore = wheel messages parsed when it arrived }
local wheels = {} -- each wheel message our parser delivered: { at, w }
local legacy = {} -- g_game.onDestinyWheel calls: { args }
local originalWarning

local function log(text)
	(originalWarning or g_logger.warning)('[WHEEL] ' .. text)
end

local function W()
	return modules.game_wheel
end

local function now()
	return g_clock.millis()
end

local function since(seconds)
	return loginAt + seconds * 1000
end

local function result(name, ok, detail)
	results[#results + 1] = { name = name, ok = ok and true or false }
	log(string.format('%s %s: %s', ok and 'PASS' or 'FAIL', name, tostring(detail)))
end

local plan = {}
local function at(seconds, fn)
	plan[#plan + 1] = { at = seconds, fn = fn }
end
local function check(seconds, name, fn)
	plan[#plan + 1] = {
		at = seconds,
		fn = function()
			local ok, passed, detail = pcall(fn)
			if not ok then
				result(name, false, 'error ' .. tostring(passed))
			else
				result(name, passed, detail)
			end
		end,
	}
end

-- the wheel messages delivered between two moments
local function wheelsBetween(fromSecond, toSecond)
	local list = {}
	for _, entry in ipairs(wheels) do
		if entry.at >= since(fromSecond) and entry.at < since(toSecond) then
			list[#list + 1] = entry.w
		end
	end
	return list
end

-- ------------------------------------------------------------------------------- round 1: the wheel message
-- the crafted message the server sends at T+6 (p4_wheel_suite.lua, addCraftedWheel)
local function crafted(ownerId)
	local w = {
		ownerId = ownerId, canUse = true, options = 2, vocation = 1, points = 70, extraPoints = 13, slots = {},
		scrolls = { { itemId = 43949, points = 13 } }, monkBonus = 0, socketed = { 1, 0 },
		gems = {
			{ index = 0, locked = false, domain = 0, quality = 2, mods = { 31, 9, 4 } },
			{ index = 1, locked = true, domain = 3, quality = 0, mods = { 48 } },
			{ index = 2, locked = false, domain = 1, quality = 1, mods = { 37, 5 } },
		},
		basicGrades = {}, basicOrder = {}, supremeGrades = {}, supremeOrder = {},
	}
	local slots = { [9] = 75, [14] = 30, [15] = 50, [16] = 20, [36] = 200 }
	for i = 1, 36 do
		w.slots[i] = slots[i] or 0
	end
	for id = 0, 48 do
		if id ~= 32 and id ~= 42 and id ~= 43 then
			w.basicGrades[id] = id % 4
			w.basicOrder[#w.basicOrder + 1] = id
		end
	end
	for id = 0, 22 do
		w.supremeGrades[id] = (id * 3) % 4
		w.supremeOrder[#w.supremeOrder + 1] = id
	end
	return w
end

-- the first difference between two values (nil when equal), as "path: got x, expected y"
local function difference(got, expected, path)
	if type(expected) ~= 'table' then
		if got ~= expected then
			return string.format('%s: got %s, expected %s', path, tostring(got), tostring(expected))
		end
		return nil
	end
	if type(got) ~= 'table' then
		return string.format('%s: got %s, expected a table', path, tostring(got))
	end
	for k, v in pairs(expected) do
		local d = difference(got[k], v, path .. '.' .. tostring(k))
		if d then
			return d
		end
	end
	for k in pairs(got) do
		if expected[k] == nil and k ~= 'at' then
			return string.format('%s.%s: unexpected %s', path, tostring(k), tostring(got[k]))
		end
	end
	return nil
end

local function round1()
	local R = 6
	check(R + 3, 'packet_after_wheel', function()
		-- the text message came after two wheel messages in the same network packet: both were parsed before it
		for _, entry in ipairs(texts) do
			if entry.text == '[wheel-suite] the message after the wheel' then
				local list = wheelsBetween(R - 1, R + 3)
				return #list >= 2, string.format('the text arrived, %d wheel messages delivered around it', #list)
			end
		end
		return false, 'the text after the two wheel messages never arrived (OTClient 4.1 threw the rest of the packet away)'
	end)
	check(R + 3, 'parse_exact', function()
		local list = wheelsBetween(R - 1, R + 3)
		if #list < 1 then
			return false, 'no wheel message delivered'
		end
		local d = difference(list[1], crafted(g_game.getLocalPlayer():getId()), 'wheel')
		return d == nil, d or 'every field as sent: 36 slices, 1 scroll, 2 socketed, 3 gems with 1-3 mods, 46 + 23 grades'
	end)
	check(R + 3, 'parse_may_not_use', function()
		local list = wheelsBetween(R - 1, R + 3)
		local w = list[2]
		if not w then
			return false, 'the second wheel message was not delivered'
		end
		return w.canUse == false and w.ownerId == g_game.getLocalPlayer():getId() and w.options == nil,
			string.format('canUse %s, ownerId %s, nothing else read', tostring(w.canUse), tostring(w.ownerId))
	end)
	check(R + 3, 'legacy_signal', function()
		-- other modules still hear g_game.onDestinyWheel, with the arguments OTClient's own parser passed
		local args = legacy[1]
		if not args then
			return false, 'g_game.onDestinyWheel never fired'
		end
		local ok = #legacy >= 2 and args[2] == 1 and args[4] == 1 and type(args[7]) == 'table' and args[7][15] == 50 and
			type(args[10]) == 'table' and args[10][1].lesserBonus == 31 and args[10][1].supremeBonus == 4 and
			args[11][48] == 0 and args[12][22] == 2 and legacy[2][2] == 0
		return ok, string.format('%d calls; first: canView %s, vocation %s, slice 15 = %s, gem 1 mods %s/%s', #legacy,
			tostring(args[2]), tostring(args[4]), tostring(args[7] and args[7][15]),
			tostring(args[10] and args[10][1] and args[10][1].lesserBonus), tostring(args[10] and args[10][1] and args[10][1].supremeBonus))
	end)
	at(R + 6, function()
		W().WheelNet.requestWheel()
	end)
	check(R + 9, 'real_wheel', function()
		local list = wheelsBetween(R + 6, R + 9)
		local w = list[#list]
		if not w then
			return false, 'no answer to the request'
		end
		local spent = 0
		for i = 1, 36 do
			spent = spent + w.slots[i]
		end
		return w.canUse and w.vocation == 1 and w.points == 70 and w.extraPoints == 0,
			string.format('canUse %s, options %s, vocation %s, points %s + %s, %d spent, %d gems revealed', tostring(w.canUse),
				tostring(w.options), tostring(w.vocation), tostring(w.points), tostring(w.extraPoints), spent, #w.gems)
	end)
	at(R + 12, function()
		W().WheelNet.requestWheel()
	end)
	check(R + 15, 'real_may_not_use', function()
		local list = wheelsBetween(R + 12, R + 15)
		local w = list[#list]
		if not w then
			return false, 'no answer to the request'
		end
		return w.canUse == false, 'an unpromoted knight: canUse ' .. tostring(w.canUse)
	end)
end

-- ------------------------------------------------------------------------------------------------- the end
local function finish()
	at(26, function()
		local pass, fail = 0, 0
		for _, r in ipairs(results) do
			if r.ok then
				pass = pass + 1
			else
				fail = fail + 1
			end
		end
		log(string.format('DONE %d passed, %d failed', pass, fail))
	end)
end

local function runPlan()
	round1()
	finish()
	table.sort(plan, function(a, b)
		return a.at < b.at
	end)
	for _, entry in ipairs(plan) do
		scheduleEvent(function()
			local ok, err = pcall(entry.fn)
			if not ok then
				log(string.format('step at %s: error %s', tostring(entry.at), tostring(err)))
			end
		end, math.floor(entry.at * 1000))
	end
end

local function onGameStart()
	if started then
		log('entered the world again')
		return
	end
	started = true
	loginAt = now()
	log('entered the world')
	runPlan()
end

local function pickCharacter(tries)
	local list = rootWidget:recursiveGetChildById('characters')
	if list and list:getChildCount() > 0 and list:isVisible() then
		for _, child in ipairs(list:getChildren()) do
			if child.characterName == cfg.character then
				list:focusChild(child)
				scheduleEvent(function()
					_G.CharacterList.doLogin()
				end, 2000)
				return
			end
		end
		log('FAIL character list: ' .. cfg.character .. ' not in it')
		return
	end
	if tries > 60 then
		log('FAIL character list: never shown')
		return
	end
	scheduleEvent(function()
		pickCharacter(tries + 1)
	end, 500)
end

local function onWheel(w)
	wheels[#wheels + 1] = { at = now(), w = w }
end

local function onLegacy(...)
	legacy[#legacy + 1] = { ... }
end

function LunarisWheelSuite.init()
	local text = g_resources.fileExists('/lunaris_wheel_suite/creds.txt') and g_resources.readFileContents('/lunaris_wheel_suite/creds.txt')
	if not text or text == '' then
		return -- not a suite run
	end
	local lines = {}
	for line in text:gmatch('[^\r\n]+') do
		lines[#lines + 1] = line
	end
	cfg = { email = lines[1], password = lines[2], character = lines[3] }
	log('start')
	g_settings.set('autoReconnect', false)
	g_settings.save()
	originalWarning = g_logger.warning
	connect(g_game, {
		onGameStart = onGameStart,
		onDestinyWheel = onLegacy,
		onTextMessage = function(mode, message)
			if type(message) == 'string' then
				texts[#texts + 1] = { at = now(), text = message }
			end
		end,
	})
	scheduleEvent(function()
		-- (game_wheel loads after the game interface: listen once every module is in)
		table.insert(W().WheelNet.listeners, onWheel)
		rootWidget:recursiveGetChildById('accountNameTextEdit'):setText(cfg.email)
		rootWidget:recursiveGetChildById('accountPasswordTextEdit'):setText(cfg.password)
		_G.EnterGame.doLogin()
		pickCharacter(0)
	end, 9000)
end

function LunarisWheelSuite.terminate()
	disconnect(g_game, { onGameStart = onGameStart, onDestinyWheel = onLegacy })
end
