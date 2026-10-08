-- Two Lunaris Client windows on one computer sharing one Remember Me device (client chat 3, 2026-10-07;
-- deploy/CLIENT-BETA-CHAT-PROMPT.md part B; Astra 04's item (16)). Test only, never shipped: deploy/ltc/feasibility/
-- twowin-run.ps1 puts this mod in mods\ with creds.txt, starts two or three processes of one build (they share its
-- settings folder, as a player's windows do) and takes it all away again. Each process takes its role (A, B or C) from
-- the variable LUNARIS_TWOWIN_ROLE and follows the runner's commands in cmd-<role>.txt, one "<n> <action> [<arg>]" line,
-- appending "<n> <result>" to out-<role>.txt (every process of a build writes one log file, so results can't go there).
-- Sign-ins go by script (the fields set, EnterGame.doLogin): this tests what each window keeps and sends, not typing
-- (keys-run and deep-run type with real keys).
--   ready          "ok" once the login screen is up
--   password 0|1   a sign-in with the password, Remember Me off or on
--   token          a sign-in with the password field empty (the remembered device's token)
--   crash          the next sign-in's answer ends the process before the client sees it (os.exit inside a callback: OTClient
--                  crashes, 0xC0000005, no settings saved: a crash between the answer and the write)
--   fail <kind>    the next sign-in does not go out, and is answered as connect, lost, busy or hold (below, g_http.post)
--   heldtoken      a sign-in by token that goes out for real, its answer held once it comes: "ok sent" (A-14's review)
--   deliver <how>  the held answer reaches the client: "lost" (as a reply lost on the way) or "real"; answers as a sign-in
--   cancelrace     a held token sign-in, Cancel, a new sign-in at once, then the held one's answer (code 30)
--   nounlock       a password sign-in without Remember Me while the lock functions are gone (an older boot step)
--   back           from the character list to the login screen (its back arrow)
--   forget         Forget This Device (the Options button's call): "ok", or "busy <words>" when it is refused for now
--   untick         Remember Me unticked as a player does (its onCheckChange forgets the device; Astra 04's A-13 review):
--                  "ok", or "busy <words>"
--   untickcard     the same on the Sign In card's box, the one the player sees (A-14's review)
--   refresh        the login screen shown again (what a window does after a box or a game ends)
--   look           the device file read again, as the login screen does when it shows (its box and hint follow)
--   state          "remembered=<0|1> box=<0|1> hint=<0|1> tokens=<sign-ins sent with a token> forgets=<forgettoken sent>"
--   exit           closes the client as its close button does (the settings saved at the exit)
-- A sign-in answers "ok chars" (the character list came), "err <code or -> <message>" (the login server's refusal, or
-- the client's own box: "Please enter your password." and the like) or "timeout" (nothing in 120 s).
local role = os.getenv('LUNARIS_TWOWIN_ROLE') or ''
local dir = g_resources.getWorkDir() .. 'mods/lunaris_twowin_test/'
local creds = {}
local file = io.open(dir .. 'creds.txt', 'rb')
if file then
	for line in file:lines() do
		creds[#creds + 1] = (line:gsub('\r$', ''))
	end
	file:close()
end
local function unhex(text)
	return (tostring(text or ''):gsub('%x%x', function(h) return string.char(tonumber(h, 16)) end))
end
local EMAIL, PASSWORD = creds[1] or '', unhex(creds[2])

local function answer(n, text)
	local out = io.open(dir .. 'out-' .. role .. '.txt', 'ab')
	if out then
		out:write(n .. ' ' .. text:gsub('[\r\n]+', ' ') .. '\n')
		out:close()
	end
end

-- what this window posts to the login server: sign-ins with a token, and forgets. "fail <kind>" makes the next sign-in
-- not go out at all, and answers it as the network or the server could: connect (IX's "Cannot connect to url": it never
-- left this computer), lost (no answer after it went: "Cannot retrieve status line"), busy (the login server's code 30,
-- before it looks at a token) or hold (no answer ever)
local tokenSignIns, forgetsSent = 0, 0
local failNext, fakeOp, heldOps = nil, 900000, {}
-- "heldtoken": the next sign-in goes out for real; its answer, once it comes, waits in held until "deliver" (the
-- client's entergame keeps its operation in HTTP.operations, whose new entry is caught here to swap its callback)
local holdNext, held = false, nil
setmetatable(HTTP.operations, { __newindex = function(t, k, v)
	if held and held.op == k and type(v) == 'table' and type(v.callback) == 'function' then
		held.callback = v.callback
		v.callback = function(data, err)
			held.data, held.err, held.came = data, err, true
		end
	end
	rawset(t, k, v)
end })
local realPost = g_http.post
g_http.post = function(url, body, ...)
	local text = tostring(body)
	local login = text:find('"type":"login"', 1, true) ~= nil
	if login and text:find('"token":"', 1, true) then
		tokenSignIns = tokenSignIns + 1
	elseif text:find('"type":"forgettoken"', 1, true) then
		forgetsSent = forgetsSent + 1
	end
	if login and holdNext then
		holdNext = false
		local op = realPost(url, body, ...)
		held = { op = op }
		return op
	end
	if login and failNext then
		local kind = failNext
		failNext = nil
		fakeOp = fakeOp + 1
		local op = fakeOp
		heldOps[#heldOps + 1] = { op = op, url = url }
		local answers = {
			connect = { 'Cannot connect to url: ' .. tostring(url) .. ' / error : connection refused (test)', '' },
			lost = { 'Cannot retrieve status line', '' },
			busy = { '', json.encode({ errorCode = 30, errorMessage = 'Too many logins at the same moment. Please wait a moment, then try again.' }) },
		}
		local answer = answers[kind]
		if answer then
			scheduleEvent(function() HTTP.onPost(op, url, answer[1], answer[2]) end, 300)
		end
		return op
	end
	return realPost(url, body, ...)
end

-- a sign-in's outcome: the login server's refusal, or the client's own (no device, another window's turn)
local outcome, crashNext = nil, false
local realOnHttpLogin = EnterGame.onHttpLogin
EnterGame.onHttpLogin = function(request, data, err)
	if crashNext then
		-- (a crash between the answer and the write: nothing after this runs, no setting is saved)
		os.exit(3)
	end
	realOnHttpLogin(request, data, err)
	if type(data) == 'table' and data.errorMessage then
		outcome = 'err ' .. tostring(data.errorCode) .. ' ' .. tostring(data.errorMessage)
	elseif err or type(data) ~= 'table' then
		outcome = 'err - ' .. tostring(err)
	end
end
local realLoginFailed = EnterGame.loginFailed
EnterGame.loginFailed = function(requestId, message, code)
	if not outcome then
		outcome = 'err ' .. tostring(code or '-') .. ' ' .. tostring(message)
	end
	return realLoginFailed(requestId, message, code)
end

local function screen()
	return LunarisScreen
end
local function loginShowing()
	return screen() ~= nil and screen().showing('login') and rootWidget:getChildById('launchOverlay') == nil
end
-- the client's "Login Error" box (not the "Connecting" one), and its words
local function errorBox()
	for _, c in ipairs(rootWidget:getChildren()) do
		-- (a MessageBoxWindow: its class name is not always UIMessageBox, deep_lib.lua's T.messageBox)
		local title = c:isVisible() and c:getChildById('content') and c:getChildById('holder') and c:getChildById('title')
		if title and title:getText() == tr('Login Error') then
			return c
		end
	end
	return nil
end
local function boxText(box)
	local content = box and box:getChildById('content')
	return content and content:getText() or ''
end
local function enterGameWindow()
	return rootWidget:getChildById('enterGame')
end
-- (the Sign In card's box and hint: what the player sees; client_entergame's own window stays hidden)
local function state()
	local box = screen() and screen().find('login', 'rememberBox')
	local hint = screen() and screen().find('login', 'passwordHint')
	return string.format('remembered=%d box=%d hint=%d tokens=%d forgets=%d',
		EnterGame.hasRememberedDevice() and 1 or 0, box and box:isChecked() and 1 or 0,
		hint and hint:isVisible() and 1 or 0, tokenSignIns, forgetsSent)
end

-- waits (100 ms steps) until test() gives a text or the time is up (then "timeout")
local function waitFor(test, seconds, done)
	local tries = math.floor(seconds * 10)
	local function step()
		local ok, result = pcall(test)
		if ok and result then
			done(result)
			return
		end
		tries = tries - 1
		if tries <= 0 then
			done('timeout')
			return
		end
		scheduleEvent(step, 100)
	end
	step()
end

-- (a refusal ends in the client's "Login Error" box, its own refusals too: closed as its OK button does) the outcome, or nil
local function takeErrorBox()
	local box = errorBox()
	if not box then
		return nil
	end
	local result = outcome or ('err - ' .. boxText(box))
	if box.ok then
		box:ok()
	else
		box:destroy()
		EnterGame.show()
	end
	return result
end

-- answers a sign-in's outcome: "ok chars" or its refusal
local function awaitSignIn(n, after)
	waitFor(function()
		if screen().showing('chars') then
			return 'ok chars'
		end
		return takeErrorBox()
	end, 120, function(result)
		if after then
			pcall(after)
		end
		answer(n, result)
	end)
end

local function signIn(n, password, remember, after)
	local window = enterGameWindow()
	window:getChildById('accountNameTextEdit'):setText(EMAIL)
	window:getChildById('accountPasswordTextEdit'):setText(password)
	if remember ~= nil then
		window:getChildById('rememberEmailBox'):setChecked(remember)
	end
	outcome = nil
	EnterGame.doLogin()
	awaitSignIn(n, after)
end

-- Forget This Device refused for now tells the player in a "Remember Me" box (A-14's review): "busy <its words>", the box
-- closed; "ok" when there is none
local function forgetOutcome()
	for _, c in ipairs(rootWidget:getChildren()) do
		local title = c:isVisible() and c:getChildById('content') and c:getChildById('holder') and c:getChildById('title')
		if title and title:getText() == tr('Remember Me') then
			local words = boxText(c)
			if c.ok then
				c:ok()
			else
				c:destroy()
			end
			return 'busy ' .. words
		end
	end
	return 'ok'
end

local actions = {
	ready = function(n)
		waitFor(function() return loginShowing() and 'ok' or nil end, 60, function(result) answer(n, result) end)
	end,
	password = function(n, arg)
		signIn(n, PASSWORD, arg == '1')
	end,
	token = function(n)
		signIn(n, '', nil)
	end,
	crash = function(n)
		crashNext = true
		answer(n, 'ok')
	end,
	fail = function(n, arg)
		failNext = arg
		answer(n, 'ok')
	end,
	heldtoken = function(n)
		holdNext, held = true, nil
		local window = enterGameWindow()
		window:getChildById('accountNameTextEdit'):setText(EMAIL)
		window:getChildById('accountPasswordTextEdit'):setText('')
		outcome = nil
		EnterGame.doLogin()
		-- "ok sent" once it went out; the client's own refusal (no device, busy, its turn) if it never did
		waitFor(function()
			if held and held.op then
				return 'ok sent'
			end
			return takeErrorBox()
		end, 120, function(result)
			if result ~= 'ok sent' then
				holdNext = false
			end
			answer(n, result)
		end)
	end,
	deliver = function(n, arg)
		local h = held
		if not h then
			answer(n, 'error nothing held')
			return
		end
		-- (the real answer comes first: the request reached the login server, whatever the client is told)
		waitFor(function() return h.came and 'came' or nil end, 30, function(came)
			if came ~= 'came' or not h.callback then
				answer(n, 'error the held answer never came')
				return
			end
			held = nil
			outcome = nil
			if arg == 'lost' then
				h.callback('', 'Cannot retrieve status line')
			else
				h.callback(h.data, h.err)
			end
			awaitSignIn(n)
		end)
	end,
	-- a token sign-in whose answer is held; the player cancels it and signs in again at once (the window's first sign-in:
	-- Cancel set the number back to 0, so the new one had the held one's number); then the held answer comes, a refusal
	-- that used no token (code 30): it must not end the new sign-in, which goes on and gets in
	cancelrace = function(n)
		failNext = 'hold'
		local window = enterGameWindow()
		window:getChildById('accountNameTextEdit'):setText(EMAIL)
		window:getChildById('accountPasswordTextEdit'):setText('')
		outcome = nil
		EnterGame.doLogin()
		scheduleEvent(function()
			for _, c in ipairs(rootWidget:getChildren()) do
				local title = c:isVisible() and c:getChildById('content') and c:getChildById('holder') and c:getChildById('title')
				if title and title:getText() == tr('Connecting') and c.cancel then
					c:cancel()
				end
			end
			scheduleEvent(function()
				signIn(n, '', nil)
				scheduleEvent(function()
					local held = heldOps[#heldOps]
					if held then
						HTTP.onPost(held.op, held.url, '', json.encode({ errorCode = 30, errorMessage = 'Too many logins at the same moment. Please wait a moment, then try again.' }))
					end
				end, 1500)
			end, 500)
		end, 800)
	end,
	-- an older boot step (an update it finished at this start) has no lock functions: a sign-in still ends its turn
	nounlock = function(n, arg)
		local window = enterGameWindow()
		window:getChildById('rememberEmailBox'):setChecked(false)
		local tryLock, unlock = LunarisFS.tryLock, LunarisFS.unlock
		LunarisFS.tryLock, LunarisFS.unlock = nil, nil
		signIn(n, PASSWORD, false, function()
			LunarisFS.tryLock, LunarisFS.unlock = tryLock, unlock
		end)
	end,
	back = function(n)
		local logout = screen().find('chars', 'logoutButton')
		logout.onClick(logout)
		waitFor(function() return loginShowing() and 'ok' or nil end, 10, function(result) answer(n, result) end)
	end,
	forget = function(n)
		EnterGame.forgetDevice()
		answer(n, forgetOutcome())
	end,
	untick = function(n)
		enterGameWindow():getChildById('rememberEmailBox'):setChecked(false)
		answer(n, forgetOutcome())
	end,
	-- the Sign In card's own box unticked (what the player clicks); its box and hint are read a moment later, after the
	-- handlers scheduled for the next tick have run
	untickcard = function(n)
		screen().find('login', 'rememberBox'):setChecked(false)
		local result = forgetOutcome()
		scheduleEvent(function() answer(n, result) end, 300)
	end,
	refresh = function(n)
		screen().show()
		answer(n, 'ok')
	end,
	-- this window reads the device file again, as its login screen does when it shows (refresh does that only when the
	-- screen was not up already): its box and hint follow
	look = function(n)
		EnterGame.refreshDevice()
		answer(n, 'ok')
	end,
	state = function(n)
		answer(n, state())
	end,
	exit = function(n)
		answer(n, 'ok')
		scheduleEvent(function() g_app.exit() end, 200)
	end,
}

-- the runner's commands, one at a time
local done = 0
local function poll()
	local cmd = io.open(dir .. 'cmd-' .. role .. '.txt', 'rb')
	if cmd then
		local line = cmd:read('*l') or ''
		cmd:close()
		local n, action, arg = line:match('^(%d+) (%a+) ?(%S*)')
		n = tonumber(n)
		if n and n > done then
			done = n
			local run = actions[action]
			if run then
				local ok, err = pcall(run, n, arg)
				if not ok then
					answer(n, 'error ' .. tostring(err))
				end
			else
				answer(n, 'error unknown action ' .. tostring(action))
			end
		end
	end
	scheduleEvent(poll, 100)
end
if role ~= '' then
	g_logger.info('[TWOWIN] window ' .. role .. ' takes its commands from cmd-' .. role .. '.txt')
	scheduleEvent(poll, 100)
end
