-- The Lunaris Client's deep check with REAL key presses and clicks (client chat, 2026-10-05; CLIENT-DEEP-DIVE.md part
-- C). Test only, never shipped: deploy/ltc/feasibility/deep-run.ps1 puts this mod in mods\ with creds.txt and takes both
-- away again. Every input comes from Windows: for each "[DEEP] DO <n> <action> <args>" line the runner sends the
-- client's window what a keyboard or a mouse would (real-input.ps1), then writes <n> into ack.txt; this mod then checks
-- what the client did. Nothing here sets a field's text, clicks a button or calls a login by script. A link a click opens
-- is recorded instead of opening the browser (g_platform.openUrl, the client's last step before Windows).
-- Results are "[DEEP] PASS/FAIL ..." lines, "[DEEP] FINDING ..." for what a person should look at, then
-- "[DEEP] DONE <passed> passed, <failed> failed". This file: the steps' machinery; deep_login.lua, deep_game.lua and
-- deep_restart.lua add the steps of each phase.
DeepTest = {}
local T = DeepTest
T.passed, T.failed = 0, 0
local finished = false

function T.log(text)
	g_logger.info('[DEEP] ' .. text)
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
function T.finding(text)
	T.log('FINDING ' .. text)
end

T.dir = g_resources.getWorkDir() .. 'mods/lunaris_deep_test/'
-- creds.txt: the phase (login, game or restart), the test account's e-mail, its password as hex of the client's own
-- letters (the runner types it; it never shows in the log), a word made for this run, the other player's name, then the
-- account's characters, highest level first
local creds = {}
local file = io.open(T.dir .. 'creds.txt', 'rb')
if file then
	for line in file:lines() do
		creds[#creds + 1] = (line:gsub('\r$', ''))
	end
	file:close()
end
local function unhex(text)
	return (tostring(text or ''):gsub('%x%x', function(h) return string.char(tonumber(h, 16)) end))
end
function T.hex(text)
	return (tostring(text):gsub('.', function(c) return string.format('%02x', c:byte()) end))
end
T.PHASE, T.EMAIL, T.PASSWORD, T.RUNWORD, T.OTHER = creds[1] or '', creds[2] or '', unhex(creds[3]), creds[4] or 'x', creds[5] or ''
T.NAMES = {}
for i = 6, #creds do
	T.NAMES[#T.NAMES + 1] = creds[i]
end
T.active = #creds >= 6

-- waits (in steps of 100 ms) until test() is true or the time is up, then calls done(result)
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

-- the steps run one after another; a step calls T.nextStep() when it is done
local steps, current = {}, 0
-- what a phase puts back when the run ends early (T.finish: a failed step, a missing row); each runs once
local cleanups = {}
function T.onFinish(fn)
	cleanups[#cleanups + 1] = fn
end
function T.finish()
	if finished then
		return
	end
	finished = true
	for _, fn in ipairs(cleanups) do
		pcall(fn)
	end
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
	end, 200)
end
function T.add(fn)
	steps[#steps + 1] = fn
end
-- a step only for one phase
function T.addFor(phase, fn)
	if T.PHASE == phase then
		T.add(fn)
	end
end

-- one real input from the runner: "[DEEP] DO <n> ..." in the log, done when ack.txt says <n>
local requests = 0
local ackRest = ''
local function acked(n)
	local f = io.open(T.dir .. 'ack.txt', 'rb')
	if not f then
		return false
	end
	local text = f:read('*a') or ''
	f:close()
	local number, rest = text:match('^%s*(%d+)%s*(.-)%s*$')
	if tonumber(number) ~= n then
		return false
	end
	ackRest = rest or ''
	return true
end
function T.request(action, args, done, seconds)
	requests = requests + 1
	local n = requests
	T.log('DO ' .. n .. ' ' .. action .. (args and args ~= '' and (' ' .. args) or ''))
	T.waitFor(function() return acked(n) end, seconds or 30, function(ok)
		done(ok, ok and ackRest or '')
	end)
end
-- an input, then a check: waits up to `seconds` for test() after the runner did the input
function T.act(action, args, test, seconds, text)
	T.request(action, args, function(ok)
		if not ok then
			T.check(false, text .. ' (the runner never did "' .. action .. '")')
			T.finish()
			return
		end
		T.waitFor(test, seconds or 3, function(result)
			T.check(result, text)
			T.nextStep()
		end)
	end)
end
-- a step that takes the window's picture (logs\deep-run\<time>\<name>.png)
function T.addShot(name, phase)
	local fn = function()
		T.request('shot', name, function()
			T.nextStep()
		end)
	end
	if phase then
		T.addFor(phase, fn)
	else
		T.add(fn)
	end
end

local function density()
	return g_window.getDisplayDensity and g_window.getDisplayDensity() or 1
end
-- a part's middle in the window's own pixels (the client divides Windows' mouse positions by its display density)
function T.middle(widget)
	local r = widget:getRect()
	local d = density()
	return string.format('%d %d', math.floor((r.x + r.width / 2) * d), math.floor((r.y + r.height / 2) * d))
end
function T.point(x, y)
	local d = density()
	return string.format('%d %d', math.floor(x * d), math.floor(y * d))
end
function T.rectArgs(widget)
	local r = widget:getRect()
	local d = density()
	return string.format('%d %d %d %d', math.floor(r.x * d), math.floor(r.y * d), math.floor(r.width * d), math.floor(r.height * d))
end
-- the parts the keys go through, from the root down (what OTClient follows for every key)
function T.chain()
	local ids, w = {}, rootWidget
	for _ = 1, 16 do
		local f = w:getFocusedChild()
		if not f then
			break
		end
		ids[#ids + 1] = f:getId()
		w = f
	end
	return table.concat(ids, ' > ')
end
-- the keys reach this widget: it and every part above it focused, and it is shown
function T.keysReach(widget)
	if not widget or not widget:isVisible() then
		return false
	end
	local w = widget
	while w and w ~= rootWidget do
		if not w:isFocused() or not w:isExplicitlyVisible() then
			return false
		end
		w = w:getParent()
	end
	return w == rootWidget
end
-- a shown window (a direct child of the root) by its id
function T.window(id)
	local w = rootWidget:getChildById(id)
	if w and w:isVisible() then
		return w
	end
	return nil
end
-- the visible popup menu's item with this text (OTClient's menus are UIPopupMenu children of the root)
function T.menuItem(text)
	local children = rootWidget:getChildren()
	for i = #children, 1, -1 do
		local menu = children[i]
		if menu:isVisible() and menu:getClassName() == 'UIPopupMenu' then
			for _, item in ipairs(menu:getChildren()) do
				local t = item.getText and item:getText() or ''
				if item:isVisible() and (t == text or t:find(text, 1, true) == 1) then
					return item
				end
			end
		end
	end
	return nil
end
function T.menuShown()
	for _, menu in ipairs(rootWidget:getChildren()) do
		if menu:isVisible() and menu:getClassName() == 'UIPopupMenu' then
			return menu
		end
	end
	return nil
end
-- a message box on the root (UIMessageBox), and its words
function T.messageBox()
	for _, c in ipairs(rootWidget:getChildren()) do
		if c:isVisible() and (c:getClassName() == 'UIMessageBox' or (c:getChildById('content') and c:getChildById('holder'))) then
			return c
		end
	end
	return nil
end
function T.boxText(box)
	local content = box and box:getChildById('content')
	return content and content:getText() or ''
end

-- a new character's first login (client chat 2, 2026-10-07; the owner, 2026-10-06: "do welcome first"): the server's
-- welcome (a dialog that takes the keys) comes alone, without Customise Character; Enter ("Let's go!", the dialog's
-- default button) closes it and only then Customise Character opens; Cancel closes that. The code before had both at
-- once (the welcome over Customise Character). Steps for a phase's step list: with check = true they check that order
-- (deep_game.lua); without, they only close what a first login opened, the way a player does (deep_minimap.lua)
local function welcomeDialog()
	local d = rootWidget:recursiveGetChildById('modalDialog')
	return d and d:isVisible() and d or nil
end
-- the window (a child of the root) that shows "Customise Character", or nil
local function outfitWindow()
	local found
	local function walk(w)
		if found or not w:isVisible() then
			return
		end
		if w.getText and w:getText() == 'Customise Character' then
			found = w
			return
		end
		for _, c in ipairs(w:getChildren()) do
			walk(c)
		end
	end
	walk(rootWidget)
	while found and found:getParent() and found:getParent() ~= rootWidget do
		found = found:getParent()
	end
	return found
end
local function buttonIn(window, text)
	local found
	local function walk(w)
		if found or not w:isVisible() then
			return
		end
		if w.getText and w:getText() == text then
			found = w
			return
		end
		for _, c in ipairs(w:getChildren()) do
			walk(c)
		end
	end
	if window then
		walk(window)
	end
	return found
end
T.welcomeDialog, T.outfitWindow, T.buttonIn = welcomeDialog, outfitWindow, buttonIn
function T.addFirstLoginSteps(check)
	local first
	T.add(function()
		-- (the welcome comes a moment after the login)
		T.waitFor(function() return welcomeDialog() ~= nil or outfitWindow() ~= nil end, 6, function(any)
			first = any
			if not any then
				T.log('NOTE no welcome and no Customise Character at this login (not a first login)')
				T.nextStep()
				return
			end
			-- (a moment more: a second window would come within it)
			scheduleEvent(function()
				local text = string.format('a first login: the welcome alone (welcome %s, Customise Character %s)',
					welcomeDialog() and 'shown' or 'not shown', outfitWindow() and 'shown' or 'not shown')
				if check then
					T.check(welcomeDialog() ~= nil and outfitWindow() == nil, text)
				else
					T.log('NOTE ' .. text)
				end
				T.nextStep()
			end, 1500)
		end)
	end)
	T.add(function()
		if not first or not welcomeDialog() then
			T.nextStep()
			return
		end
		if check then
			-- (Escape here, Enter at the minimap part's first login: the owner's choice of 2026-10-07, client chat 3's part G,
			-- modaldialog-escape.diff: Escape does what "Let's go!" does, the button the server names for both keys. It
			-- pressed "Help" before)
			T.act('key', 'escape', function() return welcomeDialog() == nil and outfitWindow() ~= nil end, 6,
				'Escape closes the welcome like "Let\'s go!", and Customise Character opens after it')
		else
			T.act('key', 'enter', function() return welcomeDialog() == nil end, 6, 'Enter closes the welcome ("Let\'s go!")')
		end
	end)
	if check then
		T.add(function()
			if not first then
				T.nextStep()
				return
			end
			-- ("Help" closes the welcome and opens Customise Character too, then sends its commands text in a text window
			-- (tibiaot_welcome.lua): only that window tells the two buttons apart; a moment for it to come)
			scheduleEvent(function()
				local text = rootWidget:getChildById('textWindow')
				local shown = text ~= nil and text:isVisible()
				T.check(not shown, shown and 'Escape pressed "Help": its commands text came in a text window' or
					'Escape pressed "Let\'s go!": no text window came (the "Help" button sends one)')
				T.nextStep()
			end, 2000)
		end)
	end
	T.add(function()
		if not first then
			T.nextStep()
			return
		end
		-- (after the welcome Customise Character comes from the server: a moment for it)
		T.waitFor(function() return buttonIn(outfitWindow(), 'Cancel') ~= nil end, 4, function(found)
			if not found then
				if check then
					T.check(false, 'Customise Character opened at this first login')
				else
					T.log('NOTE no Customise Character at this login')
				end
				T.nextStep()
				return
			end
			T.act('click', T.middle(buttonIn(outfitWindow(), 'Cancel')), function() return outfitWindow() == nil end, 5,
				'Cancel closes Customise Character')
		end)
	end)
end

-- what links the clicks opened (recorded instead of opening the browser)
T.urls = {}
local realOpenUrl
function T.lastUrl()
	return T.urls[#T.urls]
end
-- a click on a part that opens a link: passes when exactly one link opened and it is the expected one
function T.linkStep(widgetFn, expected, text)
	-- (the link this click opened: none when the part was not shown or the click opened nothing; a link an earlier
	-- step opened never counts for this one)
	local before
	T.add(function()
		local widget = widgetFn()
		before = nil
		if not widget or not widget:isVisible() then
			T.check(false, text .. ' (not shown)')
			T.nextStep()
			return
		end
		before = #T.urls
		T.act('click', T.middle(widget), function() return #T.urls > before end, 3, text .. ': it opens a link')
	end)
	T.add(function()
		local url = (before and #T.urls > before) and T.lastUrl() or ''
		local want = type(expected) == 'function' and expected() or expected
		T.check(want ~= nil and want ~= '' and url == want, text .. ' opens ' .. (url ~= '' and url or 'nothing') .. ' (expected ' .. tostring(want) .. ')')
		T.nextStep()
	end)
end

-- what the next start must find again (phase "game" writes it before the client is closed; phase "restart" reads it)
T.keep = {}
function T.saveState()
	local size = g_window.getSize()
	local lines = { 'width=' .. size.width, 'height=' .. size.height }
	for key, value in pairs(T.keep) do
		lines[#lines + 1] = key .. '=' .. tostring(value)
	end
	local f = io.open(T.dir .. 'state.txt', 'wb')
	if f then
		f:write(table.concat(lines, '\n') .. '\n')
		f:close()
	end
end
function T.loadState()
	local state = {}
	local f = io.open(T.dir .. 'state.txt', 'rb')
	if f then
		for line in f:lines() do
			local key, value = line:match('^([^=]+)=(.*)$')
			if key then
				state[key] = value
			end
		end
		f:close()
	end
	return state
end

function T.init()
	if not T.active then
		return
	end
	-- (the runner waits for this line: without it after 8 s, the start is held by What's New)
	T.log('NOTE the test is loaded (phase ' .. T.PHASE .. ')')
	realOpenUrl = g_platform.openUrl
	g_platform.openUrl = function(url, ...)
		T.urls[#T.urls + 1] = tostring(url)
		T.log('NOTE a link was opened: ' .. tostring(url))
		return true
	end
	-- (started a few seconds after the start: the launch screen first)
	scheduleEvent(T.nextStep, 3000)
end

function T.terminate()
	if realOpenUrl then
		g_platform.openUrl = realOpenUrl
	end
end
