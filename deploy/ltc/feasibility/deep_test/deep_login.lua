-- The deep check, part 1: the login screen's every control and the character list (deep_lib.lua has the machinery).
-- Phase "login" clicks everything; phase "game" only signs in and goes on into the game (deep_game.lua).
local T = DeepTest
if not T or not T.active or T.PHASE == 'cancel' then
	return
end
local S = function() return LunarisScreen end
local function part(id)
	return S().find('login', id)
end
local function chars(id)
	return S().find('chars', id)
end
local function text(id)
	return part(id):getText()
end
local function keysIn(id)
	return T.keysReach(part(id))
end
-- the names the list's rows show, top first, and the chosen one's
local function rowNames()
	local names = {}
	local box = chars('listBox')
	for _, row in ipairs(box and box:getChildren() or {}) do
		for _, c in ipairs(row:getChildren()) do
			if c:getClassName() == 'UILabel' then
				names[#names + 1] = c:getText()
				break
			end
		end
	end
	return names
end
local function rowOf(name)
	local box = chars('listBox')
	for _, row in ipairs(box and box:getChildren() or {}) do
		for _, c in ipairs(row:getChildren()) do
			if c:getClassName() == 'UILabel' and c:getText() == name then
				return row
			end
		end
	end
	return nil
end
local function chosenName()
	local box = chars('listBox')
	for _, row in ipairs(box and box:getChildren() or {}) do
		if row:isOn() then
			for _, c in ipairs(row:getChildren()) do
				if c:getClassName() == 'UILabel' then
					return c:getText()
				end
			end
		end
	end
	return ''
end
T.rowOf, T.chosenName = rowOf, chosenName
local FIRST, LAST = T.NAMES[1], T.NAMES[#T.NAMES]
-- a link's steps, in phase "login" only
local function loginLink(widgetFn, expected, text)
	if T.PHASE == 'login' then
		T.linkStep(widgetFn, expected, text)
	end
end

-- 0. the login screen is up, the launch screen gone
T.add(function()
	T.check(#T.NAMES >= 2 and T.EMAIL ~= '', 'creds.txt has the e-mail, the password and the characters')
	T.waitFor(function()
		return S() ~= nil and S().showing('login') and rootWidget:getChildById('launchOverlay') == nil
	end, 60, function(ok)
		if not T.check(ok, 'the login screen shows') then
			T.finish()
			return
		end
		scheduleEvent(T.nextStep, 1000)
	end)
end)

-- 1. Players Online: the same number the website shows (characters of players: no staff character, no staff account)
T.addFor('login', function()
	T.request('online', '', function(ok, count)
		local want = tonumber(count)
		local label = part('onlineLabel')
		local function shown()
			return tonumber((label:getText() or ''):match('^(%d+) Player'))
		end
		T.waitFor(function() return shown() ~= nil end, 15, function()
			local got = shown()
			T.check(ok and got ~= nil and got == want, string.format('the bar says "%s"; the website counts %s online', label:getText(), tostring(count)))
			T.nextStep()
		end)
	end)
end)
T.addShot('l1-login-screen', 'login')

-- 2. every link of the login screen opens its page, and only that
loginLink(function() return part('forgotLink') end, function() return Services.lostAccount or Services.websites end, '"Forgot Password?"')
loginLink(function() return part('createButton') end, function() return Services.createAccount or Services.website end, '"Create Account"')
loginLink(function() return part('guidesButton') end, function() return Services.guides or Services.website end, 'the Guides button')
loginLink(function() return part('eventsCard') end, function() return Services.events or Services.website end, 'the Events card')
loginLink(function() return part('newsCard') end, function() return part('newsCard').lunarisUrl end, 'the Latest News card')
loginLink(function() return part('websiteButton') end, function() return Services.website end, 'the website button')
T.addFor('login', function()
	local discord = part('discordButton')
	if (Services.discord or '') == '' then
		T.check(not discord:isVisible(), 'no Discord button while the build has no Discord link')
	else
		T.check(discord:isVisible(), 'the Discord button shows (the build has its link)')
	end
	T.nextStep()
end)

-- 3. the sound button turns the sound off and on, its picture with it
local soundBefore
local function audioIs(on)
	local option = modules.client_options.getOption('enableAudio')
	local playing = not g_sounds or not g_sounds.isAudioEnabled or g_sounds.isAudioEnabled() == on
	return option == on and playing
end
T.addFor('login', function()
	soundBefore = modules.client_options.getOption('enableAudio') ~= false
	T.act('click', T.middle(part('soundButton')), function() return audioIs(not soundBefore) end, 3,
		'the sound button turns the sound ' .. (soundBefore and 'off' or 'on') .. ' (the option and the sound itself)')
end)
T.addShot('l3-sound-toggled', 'login')
T.addFor('login', function()
	T.act('click', T.middle(part('soundButton')), function() return audioIs(soundBefore) end, 3, 'a second click turns it back')
end)

-- 4. the Options button opens Options, its Ok button closes it, the keys go back to the field
T.addFor('login', function()
	T.act('click', T.middle(part('optionsButton')), function() return T.window('optionsWindow') ~= nil end, 5, 'the Options button opens Options')
end)
T.addShot('l4-options', 'login')
T.addFor('login', function()
	local w = T.window('optionsWindow')
	local ok = w and (w:recursiveGetChildById('okButton') or w:recursiveGetChildById('ok') or w:recursiveGetChildById('buttonOk'))
	if not T.check(ok ~= nil, 'Options has an Ok button') then
		T.request('key', 'escape', function() T.nextStep() end)
		return
	end
	T.act('click', T.middle(ok), function() return T.window('optionsWindow') == nil and (keysIn('emailField') or keysIn('passwordField')) end, 5,
		'Ok closes Options and the keys are back in a field (' .. T.chain() .. ')')
end)

-- 5. What's New: the release's notes, or (a build that came without a release has none) the website's Changelog
T.addFor('login', function()
	local notes = LunarisLaunch and LunarisLaunch.installedNotes and LunarisLaunch.installedNotes()
	local before = #T.urls
	T.request('click', T.middle(part('whatsNewButton')), function()
		T.waitFor(function() return rootWidget:getChildById('launchOverlay') ~= nil or #T.urls > before end, 3, function(shown)
			if notes then
				T.check(shown and rootWidget:getChildById('launchOverlay') ~= nil, "What's New opens with the release's notes")
			else
				local want = (Services.website or '') .. '/changelog'
				T.check(shown and T.lastUrl() == want, "the What's New button of a build without release notes opens the website's Changelog (" .. tostring(T.lastUrl()) .. ')')
			end
			local overlay = rootWidget:getChildById('launchOverlay')
			if overlay or T.messageBox() then
				T.request('key', 'escape', function()
					T.waitFor(function() return rootWidget:getChildById('launchOverlay') == nil and T.messageBox() == nil end, 3, function(closed)
						T.check(closed, "Escape closes it")
						T.nextStep()
					end)
				end)
			else
				T.nextStep()
			end
		end)
	end)
end)

-- 6. signing in with real keys (every phase)
T.add(function()
	T.act('click', T.middle(part('emailField')), function() return keysIn('emailField') end, 3, 'a click into the e-mail field')
end)
T.add(function()
	T.act('key', 'ctrl+a', function() return part('emailField'):hasSelection() or text('emailField') == '' end, 3, 'Ctrl+A selects what it holds')
end)
T.add(function()
	T.act('type', T.hex(T.EMAIL), function() return text('emailField') == T.EMAIL end, 5, 'the e-mail typed')
end)
T.add(function()
	T.act('key', 'tab', function() return keysIn('passwordField') end, 3, 'Tab: the password field')
end)
T.add(function()
	T.act('typesecret', 'good', function() return text('passwordField') == T.PASSWORD end, 6, 'the password typed')
end)
T.add(function()
	T.act('key', 'enter', function() return S().showing('chars') end, 20, 'Enter signs in: the character list')
end)

-- 7. the character list: ten characters, the mouse wheel, the keys, every link (phase "login")
T.addFor('login', function()
	local names = rowNames()
	T.log('NOTE the list shows ' .. #names .. ' of ' .. #T.NAMES .. ' rows: ' .. table.concat(names, ', '))
	T.check(#names >= 1 and names[1] == FIRST and chosenName() == FIRST, 'the list starts with the highest level, chosen ("' .. tostring(names[1]) .. '")')
	if #names >= #T.NAMES then
		T.finding('the window shows all ' .. #T.NAMES .. ' characters at once: the wheel steps are left out')
		T.nextStep()
		return
	end
	T.act('wheel', T.middle(chars('listBox')) .. ' -1', function() return rowNames()[1] == T.NAMES[2] end, 3,
		'the mouse wheel down scrolls the list a row ("' .. tostring(rowNames()[1]) .. '" on top)')
end)
T.addShot('l7-list-scrolled', 'login')
T.addFor('login', function()
	T.act('wheel', T.middle(chars('listBox')) .. ' 1', function() return rowNames()[1] == FIRST end, 3, 'the wheel up scrolls it back')
end)
T.addFor('login', function()
	-- Down to the last character: the list follows it
	local presses = 0
	local function press()
		presses = presses + 1
		T.request('key', 'down', function(ok)
			if presses < #T.NAMES - 1 then
				press()
				return
			end
			T.waitFor(function() return chosenName() == LAST and rowOf(LAST) ~= nil end, 3, function(result)
				T.check(ok and result, 'Down nine times: the last character chosen and shown ("' .. chosenName() .. '")')
				T.nextStep()
			end)
		end)
	end
	press()
end)
T.addShot('l7-list-last', 'login')
T.addFor('login', function()
	T.act('key', 'down', function() return chosenName() == LAST end, 3, 'Down on the last character stays there')
end)
T.addFor('login', function()
	local presses = 0
	local function press()
		presses = presses + 1
		T.request('key', 'up', function(ok)
			if presses < #T.NAMES - 1 then
				press()
				return
			end
			T.waitFor(function() return chosenName() == FIRST and rowNames()[1] == FIRST end, 3, function(result)
				T.check(ok and result, 'Up nine times: the first character chosen, the list back at the top')
				T.nextStep()
			end)
		end)
	end
	press()
end)
loginLink(function() return chars('manageLink') end, function() return Services.websites or Services.website end, '"Manage Account"')
loginLink(function() return chars('vipLink') end, function() return Services.vip end, '"Get VIP" (this account has none)')
loginLink(function() return chars('eventsCard') end, function() return Services.events or Services.website end, 'the character list\'s Events card')
loginLink(function() return chars('newsCard') end, function() return chars('newsCard').lunarisUrl end, 'the character list\'s Latest News card')
T.addShot('l7-list', 'login')
-- 8. back: the arrow at the bottom left logs out to the login screen
T.addFor('login', function()
	T.act('click', T.middle(chars('logoutButton')), function() return S().showing('login') and keysIn('emailField') end, 10,
		'the back arrow: the login screen, the keys in the e-mail field')
end)
