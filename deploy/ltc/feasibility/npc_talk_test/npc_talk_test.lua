-- The Lunaris Client's NPC talk test (chat G, D113, 2026-10-16). Test only, never shipped:
-- deploy/ltc/feasibility/npc-talk-run.ps1 puts this mod in mods\ with creds.txt and takes both away again, while
-- deploy/tests/g1_talk_scene.lua (server 2) puts "Talk Tester" beside Daniel Steelsoul and says "[talk-scene] ready".
-- The character says "hi" (Default chat), then "curse", "no" and "bye" in the NPCs tab as the console sends them
-- (game_console's sendMessage). What the client got from Daniel is recorded at g_game's onTalk (the name, the mode, the
-- text, the place) and what goes over his head at g_map.addStaticText. Checks, for his five-part answer to "curse"
-- (since D113 the server sends every part in one moment, the first as mode 10 with his place, the others as CipSoft's
-- NPC_FROM, mode 11, no place):
--   - five parts, the first as NpcFromStartBlock with a place, the others as NpcFrom with none, all in one moment, about
--     1 s after the line;
--   - every part in the NPCs tab; over his head one text, the first part (the client draws a text only for a line with a
--     place: chat G's G3 shows the others there one by one, as CipSoft's client does);
--   - the client still in the game after the talk (no packet it could not read).
-- Each part is logged as "[NPCTALK] NOTE got <n> <mode> <text>" for the runner, which compares them with the server's
-- "SENT" lines. Lines "[NPCTALK] PASS/FAIL ...", then "[NPCTALK] DONE <p> passed, <f> failed".
NpcTalkTest = {}
local T = NpcTalkTest
T.passed, T.failed = 0, 0
local finished = false

function T.log(text)
	g_logger.info('[NPCTALK] ' .. text)
end
function T.check(ok, text)
	if ok then
		T.passed = T.passed + 1
	else
		T.failed = T.failed + 1
	end
	T.log((ok and 'PASS ' or 'FAIL ') .. text)
	return ok
end

T.dir = g_resources.getWorkDir() .. 'mods/lunaris_npc_talk_test/'
local cfg = {}
do
	local file = io.open(T.dir .. 'creds.txt', 'rb')
	if file then
		local lines = {}
		for line in file:lines() do
			lines[#lines + 1] = (line:gsub('\r$', ''))
		end
		file:close()
		cfg = { email = lines[1], password = lines[2], character = lines[3] }
	end
end
T.active = cfg.character ~= nil and cfg.character ~= ''

local NPC = 'Daniel Steelsoul'
local talks, statics, scene = {}, {}, {}

function T.waitFor(test, seconds, done)
	local tries = math.floor(seconds * 10)
	local function step()
		local ok, result = pcall(test)
		ok = ok and result
		if ok or tries <= 0 then
			done(ok and true or false)
			return
		end
		tries = tries - 1
		scheduleEvent(step, 100)
	end
	step()
end

local steps, current = {}, 0
function T.finish()
	if finished then
		return
	end
	finished = true
	T.log(string.format('DONE %d passed, %d failed', T.passed, T.failed))
end
function T.nextStep()
	current = current + 1
	local s = steps[current]
	if not s then
		T.finish()
		return
	end
	scheduleEvent(function()
		local ok, err = pcall(s)
		if not ok then
			T.check(false, 'step ' .. current .. ' stopped: ' .. tostring(err))
			T.finish()
		end
	end, 150)
end
local function add(fn)
	steps[#steps + 1] = fn
end

-- the console's NPCs tab and its lines
local function console()
	return modules.game_console
end
local function npcTab()
	local c = console()
	return c and c.getTab and c.getTab('NPCs')
end
local function tabLines()
	local c, tab = console(), npcTab()
	if not tab then
		return {}
	end
	local panel = c.consoleTabBar:getTabPanel(tab)
	local buffer = panel and panel:getChildById('consoleBuffer')
	local lines = {}
	for _, label in ipairs(buffer and buffer:getChildren() or {}) do
		lines[#lines + 1] = label:getText() or ''
	end
	return lines
end
-- the first letters of a part as the console and the head draw them (a keyword without its braces)
local function fragment(text)
	return (text:gsub('[{}]', '')):sub(1, 24)
end
local function inTab(text)
	local want = fragment(text)
	for _, line in ipairs(tabLines()) do
		if line:find(want, 1, true) then
			return true
		end
	end
	return false
end
local function fromNpc(since)
	local list = {}
	for i = since + 1, #talks do
		if talks[i].name == NPC then
			list[#list + 1] = talks[i]
		end
	end
	return list
end
local function sayToNpc(words)
	console().sendMessage(words, npcTab())
end
local function modeName(mode)
	if mode == MessageModes.NpcFromStartBlock then
		return 'NpcFromStartBlock'
	elseif mode == MessageModes.NpcFrom then
		return 'NpcFrom'
	end
	return tostring(mode)
end

-- ------------------------------------------------------------------ the talk
add(function()
	T.waitFor(function() return scene.ready end, 150, function(ok)
		if not T.check(ok, 'the server put the character beside ' .. NPC .. ' ("[talk-scene] ready")') then
			return T.finish()
		end
		T.nextStep()
	end)
end)
add(function()
	local before = #talks
	g_game.talk('hi')
	T.waitFor(function() return #fromNpc(before) > 0 and npcTab() ~= nil end, 8, function(ok)
		T.check(ok, '"hi" in Default chat: ' .. NPC .. '\'s greeting, the NPCs tab open')
		T.nextStep()
	end)
end)
local mark, markStatic, sentAt
add(function()
	mark, markStatic, sentAt = #talks, #statics, g_clock.millis()
	sayToNpc('curse')
	-- (D113: every part 1 s after the line; D107 had them 2 s apart, so only two by now)
	scheduleEvent(T.nextStep, 4000)
end)
add(function()
	local parts = fromNpc(mark)
	for i, p in ipairs(parts) do
		T.log(string.format('NOTE got %d %d %s', i, p.mode == MessageModes.NpcFrom and 11 or 10, p.text))
	end
	T.check(#parts == 5, '"curse": five parts from ' .. NPC .. ' within 4 s (' .. #parts .. ')')
	local modes, places = {}, {}
	for _, p in ipairs(parts) do
		modes[#modes + 1] = modeName(p.mode)
		places[#places + 1] = p.place and 'place' or 'none'
	end
	T.check(table.concat(modes, ',') == 'NpcFromStartBlock,NpcFrom,NpcFrom,NpcFrom,NpcFrom', 'the first part as NpcFromStartBlock, the others as NpcFrom (' .. table.concat(modes, ',') .. ')')
	T.check(table.concat(places, ',') == 'place,none,none,none,none', 'a place with the first part only (' .. table.concat(places, ',') .. ')')
	local spread = #parts > 0 and (parts[#parts].at - parts[1].at) or -1
	local first = #parts > 0 and (parts[1].at - sentAt) or -1
	T.check(#parts == 5 and spread <= 200, 'all five in one moment (from the first to the last: ' .. spread .. ' ms)')
	T.check(first >= 700 and first <= 2500, 'the first about 1 s after the line (' .. first .. ' ms)')
	local missing = {}
	for i, p in ipairs(parts) do
		if not inTab(p.text) then
			missing[#missing + 1] = tostring(i)
		end
	end
	T.check(#parts == 5 and #missing == 0, 'every part in the NPCs tab (missing: ' .. (#missing == 0 and 'none' or table.concat(missing, ',')) .. ')')
	-- the texts put over a head since "curse" that hold one of his parts (other NPCs' voices around him are left out)
	local heads, which = {}, {}
	for i = markStatic + 1, #statics do
		local drawn = statics[i].text:gsub('[{}]', '')
		for n, p in ipairs(parts) do
			if drawn:find(fragment(p.text), 1, true) then
				heads[#heads + 1] = drawn
				which[#which + 1] = tostring(n)
				break
			end
		end
	end
	T.check(#heads == 1 and which[1] == '1', 'over his head one text, the first part (' .. #heads .. ' texts, parts ' .. table.concat(which, ',') .. ')')
	sayToNpc('no')
	scheduleEvent(T.nextStep, 2500)
end)
add(function()
	local before = #talks
	sayToNpc('bye')
	T.waitFor(function() return #fromNpc(before) > 0 end, 6, function(ok)
		T.check(ok, '"bye": ' .. NPC .. '\'s farewell')
		T.check(g_game.isOnline(), 'the client is still in the game after the talk')
		T.nextStep()
	end)
end)
add(function()
	T.waitFor(function() return scene.done end, 70, function(ok)
		T.check(ok, 'the server put the character back ("[talk-scene] done")')
		T.nextStep()
	end)
end)
add(function()
	pcall(g_game.safeLogout)
	T.waitFor(function() return not g_game.isOnline() end, 15, function(ok)
		T.check(ok, 'the character logs out')
		T.nextStep()
	end)
end)

-- ------------------------------------------------------------------ the login (by script: the talk is what is tested)
local function pickCharacter(tries)
	local screen = _G.LunarisScreen
	if screen and screen.showing and screen.showing('chars') then
		if not screen.choose(cfg.character) then
			T.check(false, 'character list: ' .. cfg.character .. ' is in it')
			return T.finish()
		end
		scheduleEvent(function()
			screen.find('chars', 'enterButton').onClick()
		end, 2000)
		return
	end
	if tries > 60 then
		T.check(false, 'the character list was shown')
		return T.finish()
	end
	scheduleEvent(function()
		pickCharacter(tries + 1)
	end, 500)
end
local function signIn(tries)
	local screen = _G.LunarisScreen
	if not (screen and screen.showing and screen.showing('login')) then
		if tries > 60 then
			T.check(false, 'the login screen was shown')
			return T.finish()
		end
		scheduleEvent(function()
			signIn(tries + 1)
		end, 500)
		return
	end
	screen.find('login', 'emailField'):setText(cfg.email)
	screen.find('login', 'passwordField'):setText(cfg.password)
	screen.find('login', 'loginButton').onClick()
	pickCharacter(0)
end

local started = false
local realAddStaticText
local handlers = {
	onGameStart = function()
		if started then
			return
		end
		started = true
		T.log('NOTE entered the world')
		scheduleEvent(T.nextStep, 2000)
	end,
	onTalk = function(name, level, mode, text, channelId, pos)
		talks[#talks + 1] = { name = name, mode = mode, text = text, place = pos ~= nil and pos.x ~= nil and pos.x ~= 0, at = g_clock.millis() }
	end,
	onTextMessage = function(mode, message)
		local word = type(message) == 'string' and message:match('^%[talk%-scene%] (%a+)')
		if word then
			scene[word] = true
			T.log('NOTE the server said ' .. word)
		end
	end,
}

function T.init()
	if not T.active then
		return
	end
	T.log('NOTE the test is loaded')
	g_settings.set('autoReconnect', false)
	connect(g_game, handlers)
	-- what goes over a creature's head (the console makes the texts and hands them to the map)
	realAddStaticText = g_map.addStaticText
	g_map.addStaticText = function(staticText, pos)
		pcall(function()
			statics[#statics + 1] = { text = staticText:getText() or '', at = g_clock.millis() }
		end)
		return realAddStaticText(staticText, pos)
	end
	scheduleEvent(function()
		signIn(0)
	end, 4000)
end

function T.terminate()
	disconnect(g_game, handlers)
	if realAddStaticText then
		g_map.addStaticText = realAddStaticText
	end
end
