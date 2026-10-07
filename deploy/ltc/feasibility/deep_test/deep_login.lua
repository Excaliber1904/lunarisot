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

-- 0. the login screen is up, the launch screen gone. (The first start of a build with a release showed What's New
-- before this test loaded; the runner pressed Enter there, as a player would: the notes are marked seen only by Continue)
T.add(function()
	T.check(#T.NAMES >= 2 and T.EMAIL ~= '', 'creds.txt has the e-mail, the password and the characters')
	local notes = LunarisLaunch and LunarisLaunch.installedNotes and LunarisLaunch.installedNotes()
	if notes and notes.current then
		T.check(g_settings.getString('lunaris-whats-new-seen') == notes.current,
			'What\'s New showed at the first start and Enter continued it (seen: ' .. tostring(g_settings.getString('lunaris-whats-new-seen')) .. ')')
	else
		T.log('NOTE this build has no release notes: no What\'s New at its start')
	end
	T.nextStep()
end)
T.add(function()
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
	-- (other chats' bots may come and go: the bar's number is asked for again, and the website's count is taken just
	-- before and just after that answer; the bar must equal one of them)
	local label = part('onlineLabel')
	local function shown()
		return tonumber((label:getText() or ''):match('^(%d+) Player'))
	end
	T.waitFor(function() return shown() ~= nil end, 15, function()
		T.request('online', '', function(ok1, before)
			-- (the screen redraws the bar only when the number changes: the answer is given 3 s to arrive)
			if EnterGame and EnterGame.postCacheInfo then
				EnterGame.postCacheInfo()
			end
			scheduleEvent(function()
				T.request('online', '', function(ok2, after)
					local got = shown()
					T.check(ok1 and ok2 and got ~= nil and (got == tonumber(before) or got == tonumber(after)),
						string.format('the bar says "%s"; the website counts %s online (then %s)', tostring(label:getText()), tostring(before), tostring(after)))
					T.nextStep()
				end)
			end, 3000)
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

-- 4b. Repair Files from Options' footer: every file checked against the release, the answer closed with Enter
T.addFor('login', function()
	T.act('click', T.middle(part('optionsButton')), function() return T.window('optionsWindow') ~= nil end, 5, 'Options opens again')
end)
T.addFor('login', function()
	local repair = T.window('optionsWindow'):recursiveGetChildById('repairButton')
	if not T.check(repair ~= nil and repair:isVisible(), 'Options has "Repair Files"') then
		T.nextStep()
		return
	end
	-- (a build with a release checks every file; one without has nothing to check against and says so)
	T.act('click', T.middle(repair), function()
		local box = T.messageBox()
		local words = T.boxText(box)
		return words:find('as they should be', 1, true) ~= nil or words:find('no signed release', 1, true) ~= nil
			or words:find('damaged or missing', 1, true) ~= nil and words:find('Fetching', 1, true) == nil
	end, 120, '"Repair Files" checks the files and answers')
end)
T.addShot('l4b-repair', 'login')
T.addFor('login', function()
	local words = T.boxText(T.messageBox())
	T.log('NOTE Repair Files says: "' .. words .. '"')
	if words:find('no signed release', 1, true) then
		T.finding('this build has no release to check against (a test build): Repair Files said so')
	else
		T.check(words:find('as they should be', 1, true) ~= nil, 'every file is as the release lists it')
	end
	T.act('key', 'enter', function() return T.messageBox() == nil end, 3, 'Enter closes the answer')
end)
T.addFor('login', function()
	T.act('key', 'escape', function() return T.window('optionsWindow') == nil end, 5, 'Escape closes Options')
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

-- 5b. What's New closed with Enter must not reach the screen below (the review of 2026-10-06: it closed on the key's
-- down, and the press then signed in from the field). The sign-in is recorded during this step, not played
local function hasNotes()
	local notes = LunarisLaunch and LunarisLaunch.installedNotes and LunarisLaunch.installedNotes()
	return notes ~= nil
end
local recorded = { login = 0, enter = 0 }
local realLogin, realEnter
local function recordLogin(on)
	if on then
		realLogin = S().login
		S().login = function() recorded.login = recorded.login + 1 end
	elseif realLogin then
		S().login = realLogin
	end
end
local function recordEnter(on)
	if on then
		realEnter = S().enterGame
		S().enterGame = function() recorded.enter = recorded.enter + 1 end
	elseif realEnter then
		S().enterGame = realEnter
	end
end
T.addFor('login', function()
	if not hasNotes() then
		T.log('NOTE no release notes: the What\'s New + Enter steps are left out')
		T.nextStep()
		return
	end
	T.act('click', T.middle(part('whatsNewButton')), function() return rootWidget:getChildById('launchOverlay') ~= nil end, 5, "What's New opens again")
end)
T.addFor('login', function()
	if not hasNotes() then
		T.nextStep()
		return
	end
	recordLogin(true)
	recorded.login = 0
	T.request('key', 'enter', function()
		T.waitFor(function() return rootWidget:getChildById('launchOverlay') == nil end, 5, function(closed)
			scheduleEvent(function()
				recordLogin(false)
				T.check(closed and recorded.login == 0 and T.messageBox() == nil,
					string.format("Enter closes What's New and nothing more (sign-ins started: %d)", recorded.login))
				T.nextStep()
			end, 600)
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

-- Enter held on a login that takes time (7c on the character list, 9 on the login screen): one login, and it is still
-- connecting when the key is let go (the review of 2026-10-06: OTClient's "Connecting" boxes took the held key's
-- repeats, from 0.5 s on, as Enter, their Cancel, so a login slower than half a second was cancelled). The login goes to
-- the runner's silent port (it takes the connection and never answers), so it stays "Connecting" until Escape
local silentPort
local function withSilentPort(done)
	if silentPort then
		done(silentPort)
		return
	end
	T.request('silent', '', function(ok, port)
		silentPort = ok and tonumber(port) or nil
		done(silentPort)
	end)
end
local function heldEnterOnSlowLogin(what, setUp, putBack, logins, boxWords, screen)
	withSilentPort(function(port)
		if not port or not setUp(port) then
			T.check(false, what .. ': the slow login is set up (port ' .. tostring(port) .. ')')
			T.nextStep()
			return
		end
		T.request('hold', 'enter 1500', function(ok)
			scheduleEvent(function()
				local box = T.messageBox()
				local words = T.boxText(box)
				local connecting = false
				for _, w in ipairs(boxWords) do
					connecting = connecting or words:find(w, 1, true) ~= nil
				end
				T.check(ok and logins() == 1 and connecting,
					string.format('%s: Enter held for 1.5 s starts one login, still connecting when let go (logins: %d, box: "%s")', what, logins(), words))
				T.request('key', 'escape', function()
					T.waitFor(function() return T.messageBox() == nil and S().showing(screen) end, 5, function(back)
						putBack()
						T.check(back, what .. ': Escape cancels it (' .. (screen == 'login' and 'the login screen' or 'the character list') .. ' again)')
						T.nextStep()
					end)
				end)
			end, 300)
		end)
	end)
end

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
	-- (the longest name of the list, chosen: its preview keeps the whole name and the whole reward line)
	local name, reward = chars('previewName'):getText() or '', chars('previewReward'):getText() or ''
	T.check(name == LAST and not reward:find('%.%.%.$'), string.format('the preview shows the whole name and reward line ("%s", "%s")', name, reward))
	T.nextStep()
end)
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
-- (a click on the newest post's headline: the card's middle holds older headlines now, each its own link)
loginLink(function() return chars('newsTitle') end, function() return chars('newsCard').lunarisUrl end, 'the character list\'s Latest News card (its headline)')
-- 7a. the Latest News card fills its room (client chat 2, 2026-10-07; the owner chose "fill it": with ten characters the
-- card stood as tall as the list and held two lines). The newest post's words and the older headlines reach down to
-- More News at its foot (no empty band taller than two lines while something is left to show), nothing lies outside the
-- card, words end at a word, every older headline opens its post and More News the website's news. deep-run.ps1
-- -NewsPosts N put N test posts in the website's news for the run (with none: the website's own posts)
local function newsPosts()
	local bottom = modules.client_bottommenu
	return bottom and bottom.getLunarisNews and bottom.getLunarisNews() or {}
end
local function shownRows()
	local rows = {}
	for i = 1, 6 do
		local row = chars('newsOlder' .. i)
		if row and row:isVisible() then
			rows[#rows + 1] = row
		end
	end
	return rows
end
local function plainWords(text)
	return (tostring(text or ''):gsub('%s+', ' '):gsub('^ ', ''):gsub(' $', ''))
end
-- a text shown cut with "..." starts the whole text and stops at a word
local function cutAtWord(shown, whole)
	shown, whole = plainWords(shown), plainWords(whole)
	if shown == whole then
		return true
	end
	local kept = shown:match('^(.-)%.%.%.$')
	if not kept then
		return false
	end
	kept = plainWords(kept)
	return whole:sub(1, #kept) == kept and (#kept == 0 or whole:sub(#kept + 1, #kept + 1) == ' ')
end
T.addFor('login', function()
	local posts = newsPosts()
	T.log(string.format('NOTE the login server sent %d news post(s); the card shows %d older headline(s)', #posts, #shownRows()))
	local card, more = chars('newsCard'), chars('newsMore')
	if not T.check(#posts >= 1 and more ~= nil and more:isVisible(), 'the card shows the news with "More News" at its foot (' .. #posts .. ' posts)') then
		T.nextStep()
		return
	end
	local c = card:getRect()
	local parts = { chars('newsTitle'), chars('newsExcerpt'), more }
	for _, row in ipairs(shownRows()) do
		parts[#parts + 1] = row
	end
	local outside = {}
	for _, w in ipairs(parts) do
		local r = w:getRect()
		if w:isVisible() and (r.x < c.x or r.y < c.y or r.x + r.width > c.x + c.width or r.y + r.height > c.y + c.height) then
			outside[#outside + 1] = w:getId()
		end
	end
	T.check(#outside == 0, 'nothing of the news lies outside its card (' .. (#outside > 0 and table.concat(outside, ', ') or 'all inside') .. ')')
	-- the band between the words or the last headline and More News
	local bottom = c.y
	for _, w in ipairs(parts) do
		if w ~= more and w:isVisible() then
			local r = w:getRect()
			bottom = math.max(bottom, r.y + r.height)
		end
	end
	local rows = shownRows()
	local excerpt = chars('newsExcerpt'):getText() or ''
	local lineH = math.max(1, math.floor(chars('newsExcerpt'):getHeight() / math.max(1, select(2, excerpt:gsub('\n', '')) + 1)))
	local left = (#rows < math.min(6, #posts - 1)) or excerpt:find('%.%.%.$') ~= nil
	local band = more:getRect().y - bottom
	T.check(band <= 2 * math.max(lineH, 14) + 12 or not left,
		string.format('the news reaches down to More News: %d px between them (two lines are %d px; something left to show: %s)', band, 2 * math.max(lineH, 14), tostring(left)))
	-- the words and the headlines end at a word; the editor's entities came out as letters (deep-run's first test post
	-- has &rsquo; &amp; &hellip;)
	local U = LunarisUi
	if tostring(posts[1].headline):find('^Deep Check Post 1') then
		-- (the post's words as the card holds them, whatever the window's width cuts; and none left as "&...;" on the card)
		local words = U.latin1(posts[1].words)
		T.check(words:find("The moon's light falls on Thais & Carlin...", 1, true) ~= nil and not words:find('&%a+;') and not excerpt:find('&%a+;'),
			'the post\'s entities read as letters ("The moon\'s light falls on Thais & Carlin...", none left as &...;)')
	end
	T.check(cutAtWord(excerpt:gsub('\n', ' '), U.latin1(posts[1].words)), 'the newest post\'s words end at a word ("...' .. tostring(excerpt:sub(-30)):gsub('\n', ' ') .. '")')
	local cut = 0
	for i, row in ipairs(rows) do
		local p = posts[i + 1]
		local whole = p and (row:getText():match('^(.-\183 )') or '') .. U.latin1(p.headline)
		if not (p and cutAtWord(row:getText(), whole)) then
			cut = cut + 1
		end
	end
	T.check(cut == 0, 'every older headline is whole or cut at a word (' .. cut .. ' not)')
	T.nextStep()
end)
for i = 1, 6 do
	T.addFor('login', function()
		local row, p = chars('newsOlder' .. i), newsPosts()[i + 1]
		if not (row and row:isVisible() and p) then
			T.nextStep()
			return
		end
		local before = #T.urls
		T.act('click', T.middle(row), function() return #T.urls > before end, 3, 'the older headline ' .. i .. ' opens a link')
	end)
	T.addFor('login', function()
		local row, p = chars('newsOlder' .. i), newsPosts()[i + 1]
		if row and row:isVisible() and p then
			T.check(T.lastUrl() == p.url and tostring(p.url):find('/news/archive/%d+$') ~= nil, 'it opens its own post: ' .. tostring(T.lastUrl()) .. ' (expected ' .. tostring(p.url) .. ')')
		end
		T.nextStep()
	end)
end
loginLink(function() return chars('newsMore') end, function() return Services.news end, '"More News"')
T.addShot('l7-list', 'login')
-- 7b. on the character list: What's New closed with Enter enters nothing, and a held Enter enters once (the review of
-- 2026-10-06: the press after the box logged in; a held key's repeats logged in and cancelled again and again).
-- Entering is recorded during these steps, not played
T.addFor('login', function()
	if not hasNotes() then
		T.nextStep()
		return
	end
	T.act('click', T.middle(chars('whatsNewButton')), function() return rootWidget:getChildById('launchOverlay') ~= nil end, 5,
		"the character list's What's New button opens it")
end)
T.addFor('login', function()
	if not hasNotes() then
		T.nextStep()
		return
	end
	recordEnter(true)
	recorded.enter = 0
	T.request('key', 'enter', function()
		T.waitFor(function() return rootWidget:getChildById('launchOverlay') == nil end, 5, function(closed)
			scheduleEvent(function()
				recordEnter(false)
				T.check(closed and recorded.enter == 0 and S().showing('chars'),
					string.format("Enter closes What's New on the character list and enters nothing (entered: %d)", recorded.enter))
				T.nextStep()
			end, 600)
		end)
	end)
end)
-- 7c. Enter held on a game login that takes time (6b's check on the character list): one login, still connecting when
-- let go; the chosen character's row in client_entergame's hidden list points at the silent port for this step
local logins, realLoginWorld, slowRow = 0, nil, nil
T.addFor('login', function()
	T.check(T.keysReach(chars('listCard')), 'the keys are on the character list (' .. T.chain() .. ')')
	heldEnterOnSlowLogin('the character list', function(port)
		local window = rootWidget:getChildById('charactersWindow')
		local list = window and window:getChildById('characters')
		local name = chosenName()
		for _, row in ipairs(list and list:getChildren() or {}) do
			if row.characterName == name then
				slowRow = { row = row, host = row.worldHost, port = row.worldPort }
				row.worldHost, row.worldPort = '127.0.0.1', port
			end
		end
		if not slowRow then
			return false
		end
		logins = 0
		realLoginWorld = g_game.loginWorld
		g_game.loginWorld = function(...)
			logins = logins + 1
			return realLoginWorld(...)
		end
		return true
	end, function()
		if realLoginWorld then
			g_game.loginWorld = realLoginWorld
		end
		if slowRow then
			slowRow.row.worldHost, slowRow.row.worldPort = slowRow.host, slowRow.port
		end
	end, function() return logins end, { 'Connecting to game server' }, 'chars')
end)
-- 8. back: the arrow at the bottom left logs out to the login screen
T.addFor('login', function()
	T.act('click', T.middle(chars('logoutButton')), function() return S().showing('login') and keysIn('emailField') end, 10,
		'the back arrow: the login screen, the keys in the e-mail field')
end)

-- 9. (last: a slow sign-in) Enter held on the password while the sign-in takes time, as 7c on the character list: the
-- login address points at the silent port for this step
T.addFor('login', function()
	T.act('key', 'ctrl+a', function() return part('emailField'):hasSelection() or text('emailField') == '' end, 3, 'Ctrl+A in the e-mail field')
end)
T.addFor('login', function()
	T.act('type', T.hex(T.EMAIL), function() return text('emailField') == T.EMAIL end, 5, 'the e-mail typed again')
end)
T.addFor('login', function()
	T.act('key', 'tab', function() return keysIn('passwordField') end, 3, 'Tab: the password field again')
end)
T.addFor('login', function()
	T.act('typesecret', 'good', function() return text('passwordField') == T.PASSWORD end, 6, 'the password typed again')
end)
local signIns, realDoLogin, hostField, realHost = 0, nil, nil, nil
T.addFor('login', function()
	heldEnterOnSlowLogin('the login screen', function(port)
		local window = rootWidget:getChildById('enterGame')
		hostField = window and window:getChildById('serverHostTextEdit')
		if not hostField or not EnterGame or not EnterGame.doLogin then
			return false
		end
		realHost = hostField:getText()
		hostField:setText('http://127.0.0.1:' .. port .. '/login')
		signIns = 0
		realDoLogin = EnterGame.doLogin
		EnterGame.doLogin = function(...)
			signIns = signIns + 1
			return realDoLogin(...)
		end
		return true
	end, function()
		if realDoLogin then
			EnterGame.doLogin = realDoLogin
		end
		if hostField and realHost then
			hostField:setText(realHost)
		end
	end, function() return signIns end, { 'character list is being loaded', 'Connecting to login server' }, 'login')
end)

-- 10. (client chat 2, 2026-10-07; the owner's part F) the sign-in 9 cancelled went to a port that never answers, and
-- g_http runs one request at a time: before, it held the next sign-in until its 60 s limit. A password sign-in without
-- Remember Me now ends at Cancel, so the next one, to the real login server, gets through at once
T.addFor('login', function()
	T.check(not part('rememberBox'):isChecked(), 'Remember Me was off for the sign-in step 9 cancelled')
	T.act('click', T.middle(part('passwordField')), function() return keysIn('passwordField') end, 3, 'a click in the password field')
end)
T.addFor('login', function()
	T.act('typesecret', 'good', function() return text('passwordField') == T.PASSWORD end, 6, 'the password typed again')
end)
T.addFor('login', function()
	T.request('key', 'enter', function(ok)
		local started = g_clock.millis()
		T.waitFor(function() return S().showing('chars') end, 10, function(fast)
			T.check(ok and fast, string.format('Enter: the next sign-in gets through at once, the character list in %.1f s (the cancelled one no longer holds it)',
				(g_clock.millis() - started) / 1000))
			if fast then
				T.nextStep()
				return
			end
			-- (without the change: it comes when the cancelled one runs out)
			T.waitFor(function() return S().showing('chars') end, 70, function(late)
				T.log(string.format('NOTE the character list came after %.1f s (%s)', (g_clock.millis() - started) / 1000, tostring(late)))
				T.nextStep()
			end)
		end)
	end)
end)
T.addFor('login', function()
	T.act('click', T.middle(chars('logoutButton')), function() return S().showing('login') end, 10, 'the back arrow: the login screen again')
end)

-- 11. (part F; Astra 04's A-04) a sign-in with Remember Me is not ended by Cancel: it finishes in the background, to keep
-- the device's token in step with the server's. If the player then unticks Remember Me (or forgets this device in
-- Options), the token its late answer brings must not be kept, and must end on the server. The sign-in goes to the
-- silent port; its late answer is handed to the client where the network's answers come in (HTTP.onPost), with a
-- token made for this run. Everything is put back at the end (the address, every request to that port)
local lateHost, lateToken = nil, nil
local function requestsTo(url)
	local ids = {}
	for id, operation in pairs(HTTP.operations) do
		if operation.url == url then
			ids[#ids + 1] = id
		end
	end
	table.sort(ids)
	return ids
end
T.addFor('login', function()
	withSilentPort(function(port)
		local window = rootWidget:getChildById('enterGame')
		hostField = window and window:getChildById('serverHostTextEdit')
		if not port or not hostField then
			T.check(false, 'the late answer\'s sign-in is set up (port ' .. tostring(port) .. ')')
			T.nextStep()
			return
		end
		realHost = hostField:getText()
		lateHost = 'http://127.0.0.1:' .. port .. '/login'
		hostField:setText(lateHost)
		T.act('click', T.middle(part('rememberBox')), function() return part('rememberBox'):isChecked() end, 3, 'a click ticks Remember Me on This Device')
	end)
end)
-- (the sign-in of 10 had Remember Me off, so the client kept no e-mail: typed again, as in 9)
T.addFor('login', function()
	T.act('click', T.middle(part('emailField')), function() return keysIn('emailField') end, 3, 'a click in the e-mail field')
end)
T.addFor('login', function()
	T.act('key', 'ctrl+a', function() return part('emailField'):hasSelection() or text('emailField') == '' end, 3, 'Ctrl+A in the e-mail field')
end)
T.addFor('login', function()
	T.act('type', T.hex(T.EMAIL), function() return text('emailField') == T.EMAIL end, 5, 'the e-mail typed again')
end)
T.addFor('login', function()
	T.act('key', 'tab', function() return keysIn('passwordField') end, 3, 'Tab: the password field')
end)
T.addFor('login', function()
	T.act('typesecret', 'good', function() return text('passwordField') == T.PASSWORD end, 6, 'the password typed again')
end)
T.addFor('login', function()
	T.request('key', 'enter', function(ok)
		T.waitFor(function() return T.boxText(T.messageBox()):find('character list is being loaded', 1, true) ~= nil end, 5, function(connecting)
			T.check(ok and connecting, 'Enter: a sign-in with Remember Me, still connecting (box: "' .. T.boxText(T.messageBox()) .. '")')
			T.nextStep()
		end)
	end)
end)
T.addFor('login', function()
	T.act('key', 'escape', function() return T.messageBox() == nil and S().showing('login') end, 5, 'Escape cancels it')
end)
T.addFor('login', function()
	T.check(#requestsTo(lateHost) == 1, 'it goes on in the background after Cancel (' .. #requestsTo(lateHost) .. ' request)')
	T.act('click', T.middle(part('rememberBox')), function() return not part('rememberBox'):isChecked() end, 3, 'a click unticks Remember Me: this computer forgets the device')
end)
T.addFor('login', function()
	local ids = requestsTo(lateHost)
	local digits = {}
	for i = 1, 64 do
		digits[i] = string.format('%x', math.random(0, 15))
	end
	lateToken = table.concat(digits)
	-- (what the client sends meanwhile is recorded, then g_http.post is put back)
	local posted, realPost = {}, g_http.post
	g_http.post = function(url, body, ...)
		posted[#posted + 1] = { url = url, body = tostring(body) }
		return realPost(url, body, ...)
	end
	local answer = json.encode({ session = { sessionkey = 'deep-check' }, playdata = { worlds = {}, characters = {} }, remembertoken = lateToken })
	local ok, err = pcall(HTTP.onPost, ids[#ids], lateHost, '', answer)
	g_http.post = realPost
	local ended = false
	for _, p in ipairs(posted) do
		ended = ended or (p.url == lateHost and p.body:find('forgettoken', 1, true) ~= nil and p.body:find(lateToken, 1, true) ~= nil)
	end
	T.check(ok and #ids == 1, 'the late answer reached that sign-in (' .. tostring(err) .. ')')
	T.check(not EnterGame.hasRememberedDevice(lateHost), 'its token is not kept: the device stays forgotten')
	T.check(ended, 'and the token ends on the server: a forgettoken request with it (' .. #posted .. ' request(s) sent)')
	T.nextStep()
end)
T.addFor('login', function()
	if lateHost and EnterGame.hasRememberedDevice(lateHost) then
		EnterGame.forgetDevice(lateHost)
	end
	for _, id in ipairs(requestsTo(lateHost or '')) do
		HTTP.cancel(id)
	end
	if hostField and realHost then
		hostField:setText(realHost)
	end
	T.nextStep()
end)
