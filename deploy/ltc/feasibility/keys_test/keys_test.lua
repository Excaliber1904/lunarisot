-- Typing on the Lunaris Client's login screen and character list with REAL key presses and clicks (client chat,
-- 2026-10-05: the owner could not type into the login fields; deploy/CLIENT-DEEP-DIVE.md part A). Test only, never
-- shipped: deploy/ltc/feasibility/keys-run.ps1 puts this mod in mods\ with creds.txt and takes both away again.
-- Every input comes from Windows: for each "[KEYS] DO <n> <action> <args>" line the runner sends the client's window the
-- messages a keyboard or a mouse would (keys with their Shift or Ctrl held, clicks at a part's middle), then writes <n>
-- into ack.txt; this mod then checks what the client did. Nothing here sets a field's text or calls a login by script:
-- that is how every older client test signed in, and why none of them saw that no key reached these screens.
-- Results are "[KEYS] PASS/FAIL ..." lines, then "[KEYS] DONE <passed> passed, <failed> failed".
local passed, failed = 0, 0
local finished = false
local function log(text)
	g_logger.info('[KEYS] ' .. text)
end
local function check(ok, text)
	if ok then
		passed = passed + 1
	else
		failed = failed + 1
	end
	log((ok and 'PASS ' or 'FAIL ') .. text)
	return ok
end

local dir = g_resources.getWorkDir() .. 'mods/lunaris_keys_test/'
-- creds.txt: the test account's e-mail, its password as hex of the client's own letters (Latin-1; the runner types it,
-- it never shows in the log), the names of its two characters (highest level first) and a word made for this run (an
-- e-mail no account has: each run its own, so the login server's failed-login count never adds up across runs)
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
local function hex(text)
	return (tostring(text):gsub('.', function(c) return string.format('%02x', c:byte()) end))
end
local EMAIL, PASSWORD, FIRST, SECOND, RUNWORD = creds[1] or '', unhex(creds[2]), creds[3] or '', creds[4] or '', creds[5] or 'x'

-- waits (in steps of 100 ms) until test() is true or the time is up, then calls done(result)
local function waitFor(test, seconds, done)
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

-- the steps run one after another; a step calls nextStep() when it is done
local steps, current = {}, 0
local nextStep
local function finish()
	if finished then
		return
	end
	finished = true
	log(string.format('DONE %d passed, %d failed', passed, failed))
end
nextStep = function()
	current = current + 1
	local s = steps[current]
	if not s then
		finish()
		return
	end
	scheduleEvent(function()
		local ok, err = pcall(s)
		if not ok then
			check(false, 'step ' .. current .. ' stopped: ' .. tostring(err))
			finish()
		end
	end, 200)
end
local function add(fn)
	steps[#steps + 1] = fn
end
local request
-- a step that takes the window's picture (logs\keys-run\<time>\<name>.png)
local function addShot(name)
	add(function()
		request('shot', name, function()
			nextStep()
		end)
	end)
end

-- one real input from the runner: "[KEYS] DO <n> ..." in the log, done when ack.txt says <n>
local requests = 0
local ackRest = ''
-- ack.txt: "<n>", or "<n> <answer>" for an input that answers (moving)
local function acked(n)
	local f = io.open(dir .. 'ack.txt', 'rb')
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
request = function(action, args, done)
	requests = requests + 1
	local n = requests
	log('DO ' .. n .. ' ' .. action .. (args and args ~= '' and (' ' .. args) or ''))
	waitFor(function() return acked(n) end, 30, function(ok)
		done(ok, ok and ackRest or '')
	end)
end

-- an input, then a check: waits up to `seconds` for test() after the runner did the input
local function act(action, args, test, seconds, text)
	request(action, args, function(ok)
		if not ok then
			check(false, text .. ' (the runner never did "' .. action .. '")')
			finish()
			return
		end
		waitFor(test, seconds or 3, function(result)
			check(result, text)
			nextStep()
		end)
	end)
end

local S = function() return LunarisScreen end
local function part(id)
	return S().find('login', id)
end
local function chars(id)
	return S().find('chars', id)
end
-- a part's middle in the window's own pixels (the client divides Windows' mouse positions by its display density)
local function middle(widget)
	local r = widget:getRect()
	local d = g_window.getDisplayDensity and g_window.getDisplayDensity() or 1
	return string.format('%d %d', math.floor((r.x + r.width / 2) * d), math.floor((r.y + r.height / 2) * d))
end
-- the parts the keys go through, from the root down (what OTClient follows for every key)
local function chain()
	local ids, w = {}, rootWidget
	for _ = 1, 12 do
		local f = w:getFocusedChild()
		if not f then
			break
		end
		ids[#ids + 1] = f:getId()
		w = f
	end
	return table.concat(ids, ' > ')
end
-- the keys reach this field: it and every part above it focused (it then draws its blinking cursor)
local function keysIn(id)
	local field = part(id)
	return field and field:isVisible() and field:isActive() and chain() == ('lunarisScreen > signCard > ' .. id)
end
local function text(id)
	return part(id):getText()
end
local function messageBox()
	for _, c in ipairs(rootWidget:getChildren()) do
		if c:isVisible() and (c:getClassName() == 'UIMessageBox' or (c:getChildById('content') and c:getChildById('holder'))) then
			return c
		end
	end
	return nil
end
local function boxText(box)
	local content = box and box:getChildById('content')
	return content and content:getText() or ''
end
-- the chosen character's name in the list (its row is "on")
local function chosenName()
	local box = chars('listBox')
	for _, row in ipairs(box and box:getChildren() or {}) do
		if row:isOn() then
			local labels = {}
			for _, c in ipairs(row:getChildren()) do
				if c:getClassName() == 'UILabel' then
					labels[#labels + 1] = c
				end
			end
			return labels[1] and labels[1]:getText() or ''
		end
	end
	return ''
end

-- 0. the login screen is up, the launch screen gone
add(function()
	check(#creds >= 4, 'creds.txt has the e-mail, the password and two characters')
	waitFor(function()
		return S() ~= nil and S().showing('login') and rootWidget:getChildById('launchOverlay') == nil
	end, 60, function(ok)
		if not check(ok, 'the login screen shows') then
			finish()
			return
		end
		scheduleEvent(nextStep, 1000)
	end)
end)

-- 1. the keyboard is on the e-mail field from the start, and a click keeps it there
add(function()
	check(keysIn('emailField'), 'at the start the keys go to the e-mail field (' .. chain() .. ')')
	act('click', middle(part('emailField')), function() return keysIn('emailField') end, 3,
		'a click into the e-mail field: its cursor blinks, the keys go there')
end)

-- 2. Windows' own key-to-letter step (TranslateMessage in the client's loop), then the field's keys
add(function()
	act('posttype', hex('x'), function() return text('emailField') == 'x' end, 3,
		'a key press typed by Windows itself shows in the e-mail field ("x")')
end)
add(function()
	act('key', 'backspace', function() return text('emailField') == '' end, 3, 'Backspace removes it')
end)
add(function()
	act('type', hex(EMAIL), function() return text('emailField') == EMAIL end, 5,
		'the e-mail typed key by key, "@" with Shift held')
end)
add(function()
	local whole = EMAIL
	act('key', 'ctrl+a', function()
		local field = part('emailField')
		return field:hasSelection() and field:getSelection() == whole
	end, 3, 'Ctrl+A selects the whole e-mail')
end)
add(function()
	act('key', 'backspace', function() return text('emailField') == '' end, 3, 'Backspace on the selection empties the field')
end)
add(function()
	request('clip', hex(EMAIL), function(ok)
		check(ok, 'the runner put the e-mail on the clipboard')
		act('key', 'ctrl+v', function() return text('emailField') == EMAIL end, 3, 'Ctrl+V pastes the e-mail')
	end)
end)

-- 3. Tab and Shift+Tab, the hidden password
add(function()
	act('key', 'tab', function() return keysIn('passwordField') end, 3, 'Tab moves the keys to the password field')
end)
add(function()
	act('typesecret', 'good', function() return text('passwordField') == PASSWORD end, 6,
		'the password typed key by key (letters, digits, Shift signs, accented letters)')
end)
add(function()
	local field = part('passwordField')
	local shown = field:getDisplayedText()
	check(field:isTextHidden() and shown == string.rep('*', #PASSWORD) and not shown:find(PASSWORD, 1, true),
		'the password shows as stars only (' .. #shown .. ' drawn)')
	act('key', 'shift+tab', function() return keysIn('emailField') end, 3, 'Shift+Tab moves the keys back to the e-mail field')
end)
add(function()
	act('key', 'tab', function() return keysIn('passwordField') end, 3, 'Tab again: the password field')
end)
addShot('1-typed')

-- 4. clicks on the card's other parts leave the keys where they are
add(function()
	act('click', middle(part('rememberBox')), function() return part('rememberBox'):isChecked() end, 3,
		'a click ticks "Remember Me on This Device"')
end)
add(function()
	check(keysIn('passwordField'), 'after that click the keys still go to the password field (' .. chain() .. ')')
	local box = part('rememberBox')
	local r = box:getRect()
	request('click', middle(box), function(ok)
		waitFor(function() return not box:isChecked() end, 3, function(result)
			if not check(ok and result, 'a second click unticks it (this test keeps no device)') then
				-- (what lay under the click, and the box's own state, for the record)
				local under = rootWidget:recursiveGetChildByPos({ x = r.x + math.floor(r.width / 2), y = r.y + math.floor(r.height / 2) }, false)
				log(string.format('NOTE under the click: %s; box checked %s, enabled %s, hidden window box checked %s', under and under:getId() or 'nothing',
					tostring(box:isChecked()), tostring(box:isEnabled()), tostring(rootWidget:recursiveGetChildById('rememberEmailBox'):isChecked())))
				-- (unticked by a third click, so the rest of the test keeps no device)
				request('click', middle(box), function()
					waitFor(function() return not box:isChecked() end, 3, function(third)
						check(third, 'a third click unticks it')
						nextStep()
					end)
				end)
				return
			end
			nextStep()
		end)
	end)
end)
add(function()
	-- an empty spot of the card, just under the gold line above "New to LunarisOT?"
	local divider = part('signDivider'):getRect()
	local d = g_window.getDisplayDensity and g_window.getDisplayDensity() or 1
	act('click', string.format('%d %d', math.floor((divider.x + 6) * d), math.floor((divider.y + 6) * d)),
		function() return keysIn('passwordField') end, 3, 'a click on an empty spot of the card keeps the keys in the password field')
end)

-- 5. Enter logs in: the character list, and its keys
add(function()
	act('key', 'enter', function() return S().showing('chars') end, 20, 'Enter logs in: the character list shows')
end)
add(function()
	check(text('passwordField') == '' and (G.password == nil), 'the typed password left the field and memory')
	waitFor(function() return chain():find('^lunarisCharacters > listCard') ~= nil end, 3, function(ok)
		check(ok and chars('listCard'):isActive(), 'the keys go to the character list (' .. chain() .. ')')
		check(chosenName() == FIRST, 'the highest level character is chosen first ("' .. chosenName() .. '")')
		act('key', 'down', function() return chosenName() == SECOND end, 3, 'Down chooses the next character')
	end)
end)
add(function()
	act('key', 'up', function() return chosenName() == FIRST end, 3, 'Up chooses the one before')
end)
addShot('2-characters')

-- 5b. the list by mouse, and its walking outfits (owner, 2026-10-05: "animated", "slightly bigger", "log in by double
-- clicking the character"). The test stops before the game: entering is recorded, not played.
local entered, realEnter = nil, nil
local function rowWidget(n)
	local box = chars('listBox')
	return box and box:getChildren()[n]
end
local function rectArgs(widget)
	local r = widget:getRect()
	local d = g_window.getDisplayDensity and g_window.getDisplayDensity() or 1
	return string.format('%d %d %d %d', math.floor(r.x * d), math.floor(r.y * d), math.floor(r.width * d), math.floor(r.height * d))
end
add(function()
	realEnter = S().enterGame
	S().enterGame = function()
		entered = chosenName()
	end
	local row, outfit = rowWidget(1), rowWidget(1) and rowWidget(1):getChildById('outfit')
	if not check(outfit ~= nil, 'each row has its outfit') then
		nextStep()
		return
	end
	local size, rr, orr = outfit:getCreatureSize(), row:getRect(), outfit:getRect()
	log(string.format('NOTE outfit: its picture %d px (%dx) in a %d px row; row %d,%d %dx%d, place %d,%d %dx%d, picture from %d,%d',
		size, math.floor(size / 64), rr.height, rr.x, rr.y, rr.width, rr.height, orr.x, orr.y, orr.width, orr.height,
		orr.x + outfit:getPaddingLeft(), orr.y + outfit:getPaddingTop()))
	check(size >= 64 and size % 64 == 0, 'the outfit is drawn at a whole multiple of its picture (sharp)')
	local o = outfit:getRect()
	check(o.y >= rr.y and o.y + o.height <= rr.y + rr.height and o.x >= rr.x, 'the outfit\'s place lies inside its row')
	-- (the character's own part of the picture, the middle of the box, inside the row)
	request('moving', rectArgs(row), function(ok, result)
		local frames = tonumber(result) or 0
		check(ok and frames >= 3, 'the characters walk in place (' .. frames .. ' different pictures of the first row in a second)')
		nextStep()
	end)
end)
-- nothing of a walking character outside its row: the thin strips just above and below the rows show only the card,
-- so they stay still (at 2x a character once stood with its feet below its row). The cards are 94% opaque and the
-- login painting's embers drift behind them, changing such a strip a little now and then (client chat, 2026-10-06: a
-- run on the owner's copy saw it): still strips are checked with the embers hidden, so only a character drawn there can
-- move them
local function withoutEmbers(fn)
	local bg = modules.client_background and modules.client_background.getBackground and modules.client_background.getBackground()
	local particles = bg and bg:getChildById('particles')
	local shown = particles ~= nil and particles:isVisible()
	if shown then
		particles:hide()
	end
	fn(function()
		if shown then
			particles:show()
		end
	end)
end
local function stripArgs(row, below)
	local r = row:getRect()
	local d = g_window.getDisplayDensity and g_window.getDisplayDensity() or 1
	local y = below and (r.y + r.height + 1) or (r.y - 4)
	return string.format('%d %d %d %d', math.floor(r.x * d), math.floor(y * d), math.floor(r.width * d), math.floor(3 * d))
end
for _, strip in ipairs({ { 1, false, 'above the first row' }, { 1, true, 'between the first two rows' }, { 2, true, 'below the second row' } }) do
	add(function()
		withoutEmbers(function(restore)
			request('moving', stripArgs(rowWidget(strip[1]), strip[2]), function(ok, result)
				restore()
				check(ok and tonumber(result) == 1, 'no character draws ' .. strip[3] .. ' (' .. tostring(result) .. ' picture(s) there in a second)')
				nextStep()
			end)
		end)
	end)
end
add(function()
	local first = rowWidget(1):getId()
	request('click', middle(rowWidget(2)), function(ok)
		waitFor(function() return chosenName() == SECOND end, 3, function(result)
			check(ok and result, 'a click chooses the second character')
			-- (the rows stay: only the mark moved)
			check(rowWidget(1) ~= nil and rowWidget(1):getId() == first, 'the rows were not made again (their outfits keep walking)')
			nextStep()
		end)
	end)
end)
add(function()
	-- a second click well after the first: only chooses again
	scheduleEvent(function()
		act('click', middle(rowWidget(2)), function() return chosenName() == SECOND end, 3,
			'a second click 0.8 s later only chooses (no double-click)')
	end, 800)
end)
add(function()
	check(entered == nil, 'nothing entered the game by those two slow clicks')
	act('dblclick', middle(rowWidget(1)), function() return entered ~= nil end, 3,
		'a double-click on a character enters with it')
end)
add(function()
	check(entered == FIRST, 'the double-click entered with the character it was on ("' .. tostring(entered) .. '")')
	entered = nil
	act('click', middle(chars('enterButton')), function() return entered ~= nil end, 3, 'the Enter button enters')
end)
add(function()
	check(entered == chosenName() and entered == FIRST, 'the Enter button entered with the chosen character ("' .. tostring(entered) .. '")')
	entered = nil
	act('key', 'enter', function() return entered ~= nil end, 3, 'the Enter key enters')
end)
add(function()
	check(entered == FIRST, 'the Enter key entered with the chosen character ("' .. tostring(entered) .. '")')
	S().enterGame = realEnter
	nextStep()
end)

-- 5c. the account card, the gifts and the preview (owner, 2026-10-05: "Fix the VIP line", "Daily reward marker", "Big
-- preview of the chosen"). The runner gave the account 10 days of VIP and left both characters a reward to collect.
local function cardText(id)
	local widget = chars(id)
	return widget and widget:getText() or ''
end
local function inside(inner, outer)
	local a, b = inner:getRect(), outer:getRect()
	return a.x >= b.x and a.y >= b.y and a.x + a.width <= b.x + b.width and a.y + a.height <= b.y + b.height
end
add(function()
	check(cardText('accountStatus') == 'VIP \183 10 Days Left' and not chars('vipLink'):isVisible(),
		'the account card says "' .. cardText('accountStatus') .. '" (the VIP bought, not the free premium), no Get VIP link')
	check(rowWidget(1):getChildById('reward') ~= nil and rowWidget(2):getChildById('reward') ~= nil,
		'a gold gift on each character with a daily reward to collect')
	check(chars('previewOutfit'):isVisible() and cardText('previewName') == FIRST and chars('previewReward'):isVisible(),
		'the preview shows the chosen character ("' .. cardText('previewName') .. '") with "Daily Reward Ready"')
	local size, rowSize = chars('previewOutfit'):getCreatureSize(), rowWidget(1):getChildById('outfit'):getCreatureSize()
	check(size % 64 == 0 and size > rowSize, 'the preview is drawn at a whole multiple of its picture, larger than the rows (' .. size .. ' px, rows ' .. rowSize .. ')')
	check(inside(chars('previewOutfit'), chars('listCard')) and inside(chars('previewName'), chars('listCard')), 'the preview lies inside the list card')
	act('key', 'down', function() return cardText('previewName') == SECOND end, 3, 'Down: the preview shows the next character')
end)
add(function()
	act('key', 'up', function() return cardText('previewName') == FIRST end, 3, 'Up: the preview shows the first again')
end)
add(function()
	request('moving', rectArgs(chars('previewOutfit')), function(ok, result)
		local frames = tonumber(result) or 0
		check(ok and frames >= 3, 'the preview walks (' .. frames .. ' different pictures in a second)')
		nextStep()
	end)
end)
add(function()
	-- (nothing of the large character below its panel: the strip between the panel and the card's foot stays still)
	local o = chars('previewOutfit'):getRect()
	local d = g_window.getDisplayDensity and g_window.getDisplayDensity() or 1
	local strip = string.format('%d %d %d %d', math.floor(o.x * d), math.floor((o.y + o.height + 1) * d), math.floor(o.width * d), math.floor(3 * d))
	withoutEmbers(function(restore)
		request('moving', strip, function(ok, result)
			restore()
			check(ok and tonumber(result) == 1, 'nothing of the preview draws below its panel (' .. tostring(result) .. ' picture(s) there)')
			nextStep()
		end)
	end)
end)
addShot('2b-preview')
-- 5d. the Latest News card with two characters (client chat 2, 2026-10-07; the owner chose "fill it"): at its own
-- height it holds the newest post, the start of its words and More News at its foot, all inside the card, with no
-- empty band above More News (deep_login.lua checks it with ten characters and several posts)
add(function()
	-- (news or not: the login screen's entries, which every build of this card has)
	local bottomMenu = modules.client_bottommenu
	local hasNews = false
	for _, entry in ipairs(bottomMenu and bottomMenu.getLunarisEntries and bottomMenu.getLunarisEntries() or {}) do
		hasNews = hasNews or entry.headline ~= nil
	end
	if not hasNews then
		log('NOTE the login server sent no news: the Latest News card shows a hint')
		nextStep()
		return
	end
	local card, more = chars('newsCard'), chars('newsMore')
	if not check(more ~= nil and more:isVisible(), 'the Latest News card ends with More News') then
		nextStep()
		return
	end
	local title, words = chars('newsTitle'), chars('newsExcerpt')
	check(inside(title, card) and inside(more, card) and (not words:isVisible() or inside(words, card)), 'the news lies inside its card')
	local t, w = title:getRect(), words:getRect()
	local bottom = math.max(t.y + t.height, words:isVisible() and (w.y + w.height) or 0)
	local band = more:getRect().y - bottom
	check(band >= 0 and band <= 2 * (more:getHeight() + 6), string.format('no empty band above More News (%d px)', band))
	nextStep()
end)
-- 6. Log Out, then the messages a login can bring: each closed with a key, the keys back in the field to fill
add(function()
	act('click', middle(chars('logoutButton')), function() return S().showing('login') and keysIn('emailField') end, 10,
		'Log Out: the login screen, the keys in the e-mail field')
end)
add(function()
	-- (login-tokens.diff: without "Remember Me on This Device" a login keeps nothing on this computer)
	check(text('emailField') == '' and text('passwordField') == '', 'without Remember Me neither field kept anything')
	act('type', hex(EMAIL), function() return text('emailField') == EMAIL end, 5, 'the e-mail typed again')
end)
add(function()
	act('key', 'enter', function() return messageBox() ~= nil end, 5, 'Enter with no password: a message box comes')
end)
add(function()
	local message = boxText(messageBox())
	check(message == tr('Please enter your password.'), 'it asks for the password: "' .. message .. '"')
	act('key', 'enter', function() return messageBox() == nil and keysIn('passwordField') end, 5,
		'Enter closes it and the keys go to the password field')
end)
add(function()
	act('type', hex('wrong-1234'), function() return text('passwordField') == 'wrong-1234' end, 5, 'a wrong password typed')
end)
add(function()
	act('key', 'enter', function() return messageBox() ~= nil end, 20, 'Enter sends it: a message box comes')
end)
add(function()
	local message = boxText(messageBox())
	check(message:find('not correct') ~= nil, 'the server\'s message: "' .. message .. '"')
	act('key', 'enter', function() return messageBox() == nil and S().showing('login') and keysIn('passwordField') end, 5,
		'Enter closes the message: the login screen, the keys in the password field')
end)
add(function()
	check(text('emailField') == EMAIL and text('passwordField') == '', 'the e-mail is kept, the password field emptied')
	act('type', hex('k'), function() return text('passwordField') == 'k' end, 3, 'typing works again at once')
end)

-- 7. special letters and a space in an e-mail: shown as typed, sent, answered calmly
local odd = '\233 \241\252.' .. RUNWORD -- e, n and u with accents (Latin-1), a space, and this run's word
add(function()
	act('click', middle(part('emailField')), function() return keysIn('emailField') end, 3, 'a click back into the e-mail field')
end)
add(function()
	act('key', 'ctrl+a', function() return part('emailField'):hasSelection() end, 3, 'Ctrl+A selects it')
end)
add(function()
	act('type', hex(odd), function() return text('emailField') == odd end, 5,
		'e, n, u with accents and a space show in the e-mail field as typed')
end)
addShot('3-accents')
add(function()
	act('key', 'enter', function() return messageBox() ~= nil end, 20,
		'Enter sends it (the password field still holds "k"): a message box comes')
end)
add(function()
	local message = boxText(messageBox())
	check(message:find('not correct') ~= nil, 'the server answers calmly: "' .. message .. '"')
	act('key', 'escape', function() return messageBox() == nil and S().showing('login') and (keysIn('passwordField') or keysIn('emailField')) end, 5,
		'Escape closes the message, the keys are back in a field')
end)

-- 8. Options and What's New from the bar give the keys back when they close
add(function()
	act('click', middle(part('optionsButton')), function()
		local options = rootWidget:getChildById('optionsWindow')
		return options and options:isVisible()
	end, 5, 'the Options button opens Options')
end)
add(function()
	act('key', 'escape', function()
		local options = rootWidget:getChildById('optionsWindow')
		return options and not options:isVisible() and (keysIn('passwordField') or keysIn('emailField'))
	end, 5, 'Escape closes Options and the keys are back in the field')
end)
add(function()
	local id = keysIn('emailField') and 'emailField' or 'passwordField'
	local before = text(id)
	act('type', hex('q'), function() return text(id) == before .. 'q' end, 3, 'typing works after Options')
end)
-- (What's New shows the installed release's notes: a build made without a release has none, and the step is left out)
local function hasNotes()
	return LunarisLaunch and LunarisLaunch.installedNotes and LunarisLaunch.installedNotes() ~= nil
end
add(function()
	if not hasNotes() then
		log("NOTE this build has no release notes: the What's New steps are left out")
		nextStep()
		return
	end
	act('click', middle(part('whatsNewButton')), function() return rootWidget:getChildById('launchOverlay') ~= nil end, 5,
		"the What's New button opens What's New")
end)
add(function()
	if not hasNotes() then
		nextStep()
		return
	end
	act('key', 'enter', function()
		return rootWidget:getChildById('launchOverlay') == nil and (keysIn('passwordField') or keysIn('emailField'))
	end, 5, "Enter closes What's New and the keys are back in the field")
end)
add(function()
	if not hasNotes() then
		nextStep()
		return
	end
	local id = keysIn('emailField') and 'emailField' or 'passwordField'
	local before = text(id)
	act('type', hex('w'), function() return text(id) == before .. 'w' end, 3, "typing works after What's New")
end)

-- 9. a second login, after the account's VIP ended and the first character took its daily reward (the runner's
-- "collected"): "No VIP" with Get VIP, the gift only where a reward is left, and the preview saying so
add(function()
	request('collected', '', function(ok)
		check(ok, 'the runner ended the VIP and took the first character\'s daily reward')
		act('click', middle(part('emailField')), function() return keysIn('emailField') end, 3, 'a click into the e-mail field')
	end)
end)
add(function()
	act('key', 'ctrl+a', function() return part('emailField'):hasSelection() or text('emailField') == '' end, 3, 'Ctrl+A selects what it holds')
end)
add(function()
	act('type', hex(EMAIL), function() return text('emailField') == EMAIL end, 5, 'the e-mail typed over it')
end)
add(function()
	act('key', 'tab', function() return keysIn('passwordField') end, 3, 'Tab: the password field')
end)
add(function()
	act('key', 'ctrl+a', function() return part('passwordField'):hasSelection() or text('passwordField') == '' end, 3, 'Ctrl+A selects what it holds')
end)
add(function()
	act('typesecret', 'good', function() return text('passwordField') == PASSWORD end, 6, 'the password typed over it')
end)
add(function()
	act('key', 'enter', function() return S().showing('chars') end, 20, 'Enter logs in again')
end)
add(function()
	check(cardText('accountStatus') == 'No VIP' and chars('vipLink'):isVisible() and cardText('vipLink') == 'Get VIP',
		'the account card says "' .. cardText('accountStatus') .. '" and offers "' .. cardText('vipLink') .. '"')
	check(rowWidget(1):getChildById('reward') == nil and rowWidget(2):getChildById('reward') ~= nil,
		'the gift only on the character whose reward is left')
	check(cardText('previewName') == FIRST and not chars('previewReward'):isVisible(), 'the preview: the first character, no "Daily Reward Ready"')
	act('key', 'down', function() return cardText('previewName') == SECOND and chars('previewReward'):isVisible() end, 3,
		'Down: the second character, with "Daily Reward Ready"')
end)
addShot('3b-second-login')
add(function()
	act('click', middle(chars('logoutButton')), function() return S().showing('login') end, 10, 'Log Out: back to the login screen')
end)

-- this test never plays: if anything takes a character into the game, it is a failure and the character leaves at once
-- (keys-run.ps1 then waits for the server to see it go before it removes the test account)
connect(g_game, { onGameStart = function()
	check(false, 'a character entered the game (this test must stop at the character list): logged out at once')
	g_game.forceLogout()
end })

-- (started a few seconds after the start: the launch screen first)
scheduleEvent(nextStep, 3000)
