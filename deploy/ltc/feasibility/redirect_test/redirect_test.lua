-- A login never follows a redirect (client chat 3, 2026-10-07; deploy/CLIENT-BETA-CHAT-PROMPT.md part C; Astra 04's
-- B-04). Test only, never shipped: deploy/ltc/feasibility/redirect-run.ps1 puts this mod in mods\ with targets.txt and
-- runs a local redirector (a sign-in's address answers 301, 302, 307 or 308, pointing to a catcher on another port) and
-- the catcher. For each code the mod signs in by script to http://127.0.0.1:<redirector>/login/<code> with a made-up
-- e-mail and password and logs what the client showed; the runner then reads what reached the catcher. Then Remember Me:
-- a device kept for the redirector's /login/token/307 (its answer to a sign-in with the password and Remember Me is a
-- new token), a sign-in by that token and Forget This Device, both answered with a 307. Then a plain GET through g_http to
-- the redirector (every request, not only the login), and a sign-in to a plain-http address that is not this computer,
-- which must be refused before anything is sent. Results: "[REDIRECT] ..." lines, then "[REDIRECT] DONE".
local dir = g_resources.getWorkDir() .. 'mods/lunaris_redirect_test/'
local targets = {}
local file = io.open(dir .. 'targets.txt', 'rb')
if file then
	for line in file:lines() do
		targets[#targets + 1] = (line:gsub('\r$', ''))
	end
	file:close()
end
local BASE, EMAIL, PASSWORD, FAR = targets[1] or '', targets[2] or '', targets[3] or '', targets[4] or ''
local function log(text)
	g_logger.info('[REDIRECT] ' .. text)
end

-- every post the client makes to the test's addresses (the redirector's or the far one: the client's own posts at its
-- start, such as the news it asks the login server for, are not counted), the last one's operation, and the posts
-- answered (their error, '' for none)
local posts = {}
local lastOperation = nil
local answered = {}
local realPost = g_http.post
g_http.post = function(url, ...)
	local operation = realPost(url, ...)
	local text = tostring(url)
	if (BASE ~= '' and text:sub(1, #BASE) == BASE) or (FAR ~= '' and text:sub(1, #FAR) == FAR) then
		posts[#posts + 1] = text
		lastOperation = operation
	end
	return operation
end
local function onPostAnswered(operationId, url, err)
	answered[operationId] = tostring(err or '')
end
connect(g_http, { onPost = onPostAnswered })

local function screen()
	return LunarisScreen
end
local function errorBox()
	for _, c in ipairs(rootWidget:getChildren()) do
		local title = c:isVisible() and c:getChildById('content') and c:getChildById('holder') and c:getChildById('title')
		if title and title:getText() == tr('Login Error') then
			return c
		end
	end
	return nil
end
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

local window = nil
local realHost = nil
-- a sign-in to url; done(what the client showed, how many posts it made). opts.password '' signs in by the remembered
-- device's token; opts.remember ticks Remember Me on This Device
local function signInTo(url, done, opts)
	opts = opts or {}
	window:getChildById('serverHostTextEdit'):setText(url)
	window:getChildById('accountNameTextEdit'):setText(EMAIL)
	window:getChildById('accountPasswordTextEdit'):setText(opts.password or PASSWORD)
	window:getChildById('rememberEmailBox'):setChecked(opts.remember == true)
	local before = #posts
	EnterGame.doLogin()
	waitFor(function()
		if screen().showing('chars') then
			return 'the character list'
		end
		local box = errorBox()
		if box then
			local content = box:getChildById('content')
			local text = content and content:getText() or ''
			if box.ok then
				box:ok()
			else
				box:destroy()
				EnterGame.show()
			end
			return 'box: ' .. text
		end
		return nil
	end, 70, function(result)
		done(result, #posts - before)
	end)
end

local codes = { 301, 302, 307, 308 }
local function finish()
	g_http.post = realPost
	disconnect(g_http, { onPost = onPostAnswered })
	if window and realHost then
		window:getChildById('serverHostTextEdit'):setText(realHost)
	end
	log('DONE')
end
local function farHttp()
	-- a plain-http address that is not this computer: nothing may be sent there
	signInTo(FAR, function(result, posted)
		log(string.format('far %s posts=%d %s', FAR, posted, result))
		finish()
	end)
end
local function plainGet()
	-- any request, not only the login: a GET through g_http to the redirector
	HTTP.get(BASE .. '/get/301', function(data, err)
		log(string.format('get 301 err=%s', tostring(err)))
		farHttp()
	end)
end
local function remembered(host)
	return EnterGame.hasRememberedDevice(host) and 1 or 0
end
-- the last post's answer: done(how many posts since before, its error or 'none')
local function afterPosts(before, done)
	local operation = #posts > before and lastOperation or nil
	waitFor(function() return operation == nil or answered[operation] ~= nil end, 15, function()
		done(#posts - before, operation and tostring(answered[operation]) or 'none')
	end)
end
local function tokenCase()
	-- Remember Me: the device kept for this address and its token sign-in, answered with a redirect; the next sign-in by
	-- token (the token is never sent again: it ends with a forget, which the redirect meets too); then a new device and
	-- Forget This Device (as Options does)
	local host = BASE .. '/login/token/307'
	local token, password = { password = '', remember = true }, { remember = true }
	signInTo(host, function(result)
		log(string.format('token setup remembered=%d %s', remembered(host), result))
		scheduleEvent(function()
			signInTo(host, function(result2, posted)
				log(string.format('token 307 posts=%d remembered=%d %s', posted, remembered(host), result2))
				scheduleEvent(function()
					local before = #posts
					signInTo(host, function(result3)
						afterPosts(before, function(posted3, err3)
							log(string.format('token again posts=%d err=%s remembered=%d %s', posted3, err3, remembered(host), result3))
							signInTo(host, function(result4)
								log(string.format('token setup2 remembered=%d %s', remembered(host), result4))
								local before5 = #posts
								EnterGame.forgetDevice(host)
								afterPosts(before5, function(posted5, err5)
									log(string.format('forget 307 posts=%d err=%s remembered=%d', posted5, err5, remembered(host)))
									scheduleEvent(plainGet, 300)
								end)
							end, password)
						end)
					end, token)
				end, 300)
			end, token)
		end, 300)
	end, password)
end
local function nextCode(i)
	if i > #codes then
		tokenCase()
		return
	end
	signInTo(BASE .. '/login/' .. codes[i], function(result, posted)
		log(string.format('login %d posts=%d %s', codes[i], posted, result))
		scheduleEvent(function() nextCode(i + 1) end, 300)
	end)
end

scheduleEvent(function()
	waitFor(function() return screen() ~= nil and screen().showing('login') and rootWidget:getChildById('enterGame') ~= nil end, 30, function(ok)
		if ok ~= true then
			log('FAIL the login screen did not show')
			log('DONE')
			return
		end
		if BASE == '' or EMAIL == '' then
			log('FAIL targets.txt is missing')
			log('DONE')
			return
		end
		window = rootWidget:getChildById('enterGame')
		realHost = window:getChildById('serverHostTextEdit'):getText()
		nextCode(1)
	end)
end, 3000)
