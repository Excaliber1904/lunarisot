-- "Remember Me on This Device" end to end in the Lunaris Client (client launch chat, 2026-10-04; deploy/ltc/fixes/
-- login-tokens.diff). Test only, never shipped: deploy/ltc/feasibility/login-run.ps1 puts this mod in mods\ with
-- creds.txt (e-mail, password, character) and takes both away again. Results are "[LOGIN] ..." lines in the log:
--   A. the box ticked, a login with the password: the character list, a device token kept, no password kept;
--   B. the password field empty: the token logs in, and the kept token is replaced;
--   C. the box unticked: the device is forgotten here (and on the server: the runner checks the database);
--   D. an empty password with no device: refused here, never sent;
--   E. a wrong password: the server's message; the password field emptied, the e-mail kept.
-- Played as a player would on LunarisOT's login screen and character list (client_lunaris_screen, owner D68): typed into
-- the Sign In card, its box ticked or unticked, its Sign In button, the list's Log Out button. client_entergame's own
-- windows stay hidden behind them and keep the logic.
local passed, failed = 0, 0
local function log(text)
	g_logger.warning('[LOGIN] ' .. text)
end
local function check(ok, text)
	if ok then
		passed = passed + 1
	else
		failed = failed + 1
	end
	log((ok and 'PASS ' or 'FAIL ') .. text)
end

local creds = {}
local file = io.open(g_resources.getWorkDir() .. 'mods/lunaris_login_test/creds.txt', 'rb')
if file then
	for line in file:lines() do
		creds[#creds + 1] = (line:gsub('\r$', ''))
	end
	file:close()
end

local function w(id)
	return rootWidget:recursiveGetChildById(id)
end
local function host()
	return w('serverHostTextEdit'):getText()
end
-- the device token as this computer keeps it, sealed ('' when there is none): in a file of its own in the settings folder
-- since client chat 3 (2026-10-07, lunaris-device.json; it was the node lunarisDevice of config.otml)
local function keptToken()
	local text = ''
	if LunarisFS and LunarisFS.readSettings then
		text = LunarisFS.readSettings('lunaris-device.json') or ''
	end
	local ok, data = pcall(json.decode, text)
	local devices = ok and type(data) == 'table' and data.devices
	local device = type(devices) == 'table' and devices[host()]
	return type(device) == 'table' and tostring(device.token or '') or ''
end
local function settingsText()
	local dir = g_resources.getWriteDir()
	if not dir:find('[/\\]$') then
		dir = dir .. '/'
	end
	local f = io.open(dir .. 'config.otml', 'rb')
	if not f then
		return ''
	end
	local text = f:read('*a')
	f:close()
	return text
end

-- the error boxes the login shows: recorded and closed as a player's OK would
local boxes = {}
local realErrorBox = displayErrorBox
displayErrorBox = function(title, message)
	boxes[#boxes + 1] = { title = title, message = message }
	local box = realErrorBox(title, message)
	scheduleEvent(function()
		if box and not box:isDestroyed() then
			box:ok()
		end
	end, 200)
	return box
end

-- waits (in steps of 250 ms) until test() is true or the time is up, then calls done(result)
local function waitFor(test, seconds, done)
	local tries = math.floor(seconds * 4)
	local function step()
		local ok = test()
		if ok or tries <= 0 then
			done(ok)
			return
		end
		tries = tries - 1
		scheduleEvent(step, 250)
	end
	step()
end
local function screen()
	return LunarisScreen
end
-- a part of the Sign In card
local function card(id)
	return screen().find('login', id)
end
local function characterListShown()
	return screen().showing('chars')
end
local function backToLogin()
	if screen().showing('chars') then
		screen().find('chars', 'logoutButton').onClick()
	end
	EnterGame.show()
end
local function login(email, password, remember)
	card('emailField'):setText(email)
	card('passwordField'):setText(password)
	card('rememberBox'):setChecked(remember)
	card('loginButton').onClick()
end

local function finish()
	displayErrorBox = realErrorBox
	backToLogin()
	log(string.format('DONE %d passed, %d failed', passed, failed))
end

local function stepE()
	local before = #boxes
	login(creds[1], 'not-' .. tostring(creds[2]), false)
	waitFor(function() return #boxes > before end, 15, function(ok)
		local box = boxes[#boxes] or {}
		check(ok and tostring(box.message):find('not correct') ~= nil, 'E. a wrong password: the server\'s message ("' .. tostring(box.message) .. '")')
		check(card('passwordField'):getText() == '' and card('emailField'):getText() == creds[1] and w('accountPasswordTextEdit'):getText() == '', 'E. the password field is emptied, the e-mail kept')
		finish()
	end)
end

local function stepD()
	local before = #boxes
	login(creds[1], '', false)
	waitFor(function() return #boxes > before end, 5, function(ok)
		local box = boxes[#boxes] or {}
		check(ok and box.message == tr('Please enter your password.'), 'D. no password and no device: "' .. tostring(box.message) .. '", nothing sent')
		check(not characterListShown(), 'D. ... and no login happened')
		scheduleEvent(stepE, 800)
	end)
end

local function stepC()
	backToLogin()
	-- (the player unticks the card's box: client_entergame's own box follows it and forgets the device)
	card('rememberBox'):setChecked(false)
	check(not EnterGame.hasRememberedDevice(host()) and keptToken() == '', 'C. unticking the box forgets the device here')
	check(not card('passwordHint'):isVisible(), 'C. ... and the card no longer says "Remembered on this device"')
	log('forgotten') -- the runner checks the server's table after this line
	scheduleEvent(stepD, 1500)
end

local function stepB(firstToken)
	backToLogin()
	check(card('rememberBox'):isChecked() and card('passwordHint'):isVisible() and card('emailField'):getText() == creds[1], 'B. back at the card: the e-mail, the box ticked, "Remembered on this device"')
	login(creds[1], '', true)
	waitFor(characterListShown, 15, function(ok)
		check(ok, 'B. with the password field empty, the device token logs in')
		check(keptToken() ~= '' and keptToken() ~= firstToken, 'B. ... and the kept token was replaced by the server\'s next one')
		check(G.password == nil, 'B. no password in memory')
		scheduleEvent(stepC, 1000)
	end)
end

local function stepA()
	if #creds < 2 then
		check(false, 'creds.txt has the e-mail and the password')
		finish()
		return
	end
	check(not settingsText():find('\n%s*password:%s*%S') and not settingsText():find('autologin'), 'at the start the settings hold no saved password and no auto login')
	login(creds[1], creds[2], true)
	waitFor(characterListShown, 15, function(ok)
		check(ok, 'A. the box ticked, a login with the password: the character list')
		local token = keptToken()
		check(token ~= '' and EnterGame.hasRememberedDevice(host()), 'A. the device token is kept')
		check(G.password == nil and w('accountPasswordTextEdit'):getText() == '' and card('passwordField'):getText() == '', 'A. the password left memory and both fields')
		g_configs.saveSettings()
		local text = settingsText()
		check(not text:find(creds[2], 1, true) and not text:find('\n%s*password:%s*%S'), 'A. the saved settings hold no password')
		check(not text:find('lunarisDevice', 1, true), 'A. config.otml holds no device (it has a file of its own: client chat 3)')
		scheduleEvent(function() stepB(token) end, 1000)
	end)
end

-- the login screen is up (after the launch screens) and the game files loaded a few seconds after the start
scheduleEvent(function()
	waitFor(function() return screen() ~= nil and screen().showing('login') end, 30, function(ok)
		if not ok then
			check(false, 'the login screen shows')
			finish()
			return
		end
		stepA()
	end)
end, 9000)
