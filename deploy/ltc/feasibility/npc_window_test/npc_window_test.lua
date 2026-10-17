-- The Lunaris Client's NPC Dialog Window test (chat G, part G3, the owner's D113, 2026-10-16). Test only, never shipped:
-- deploy/ltc/feasibility/npc-window-run.ps1 puts this mod in mods\ with creds.txt and takes both away again, while
-- deploy/tests/g3_window_scene.lua (server 2) puts "Talk Tester" beside Daniel Steelsoul and says "[talk-scene] ready
-- <way off>". The character talks as a player does: "hi" in Local Chat; "job" typed with real keys into the console
-- (its NPCs tab: typing stays there, as on 15.11) and the window's buttons clicked with the real mouse (the runner's
-- real-input.ps1, as keys-run.ps1: "[NPCWIN] DO <n> <action> <args>", answered in ack.txt); a word in a line clicked by
-- its text handler (where a word is drawn is not known to the test); later lines as the console's NPCs tab sends them;
-- steps walked. The parts:
--   A. no reveal (as in Tibia): the greeting opens the window in a side panel (its title, "HH:MM Talking to Daniel
--      Steelsoul", his greeting with "Banor" as a word to click; his buttons yes, no, bye, sail), the trade window stays
--      shut, the NPCs tab comes to the front (15.11); "job" typed in the console: the player's line, then his answer, in
--      the window too; "Edron" clicked in it: his answer to that; "curse": his five parts in the window and the console at
--      once, over his head the first at once and the second about 4.6 s later (CipSoft's pace); "no" clicked: the talk
--      and the window go on (G3's review); "bye" clicked: the window shuts and empties, his farewell in the console, the
--      console's line still has the keyboard;
--   B. the reveal (Options > Console > Reveal NPC Answers, every 2 s): "curse" part by part in the window, the console
--      and over his head alike; an event message waits for the last part; "no" said shows the rest at once, before the
--      "no";
--   C. walking off (until more than 4 squares from Daniel, at most six steps): the server ends the talk and the window
--      shuts;
--   D. two NPCs (the scene brings Ebenizer, a banker): one "hi", both in the window with a "Talking to" line each, the
--      title and the buttons of the NPC the server names last (Ebenizer: yes, no, bye, deposit all, withdraw, balance;
--      Daniel: yes, no, bye, sail); "bye": the window shuts when both said farewell;
--   E. the trade (the scene puts the character beside Chrystal with 10 gold): a real click on her button "trade" opens
--      the trade window, a label bought (1 gold: the client's money, then the scene's own count at "done"), "bye" shuts
--      both windows.
-- Pictures for the look check: npcwin_daniel.png (A, after "curse"), npcwin_two.png (D). Lines "[NPCWIN] PASS/FAIL
-- ...", then "[NPCWIN] DONE <p> passed, <f> failed".
NpcWindowTest = {}
local T = NpcWindowTest
T.passed, T.failed = 0, 0
local finished = false

function T.log(text)
	g_logger.info('[NPCWIN] ' .. text)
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

T.dir = g_resources.getWorkDir() .. 'mods/lunaris_npc_window_test/'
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

local DANIEL, EBENIZER, CHRYSTAL = 'Daniel Steelsoul', 'Ebenizer', 'Chrystal'
local talks, statics, scene, heard = {}, {}, {}, {}
local inTrade = false -- part E's trade: the server's messages are logged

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
	pcall(modules.client_options.setOption, 'npcRevealPace', 0)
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

-- real Windows input from the runner (real-input.ps1, as keys-run.ps1): "[NPCWIN] DO <n> <action> <args>" in the log,
-- the runner's answer "<n> <result>" in ack.txt
local doCount = 0
local function realInput(action, arg, done)
	doCount = doCount + 1
	local n = doCount
	T.log(string.format('DO %d %s %s', n, action, arg or ''))
	local result
	T.waitFor(function()
		local file = io.open(T.dir .. 'ack.txt', 'rb')
		if not file then
			return false
		end
		local text = file:read('*a') or ''
		file:close()
		local got, rest = text:match('^(%d+)%s*(.*)$')
		if tonumber(got) == n then
			result = rest
			return true
		end
		return false
	end, 15, function(ok)
		done(ok, result)
	end)
end
local function hex(text)
	return (text:gsub('.', function(c) return string.format('%02x', c:byte()) end))
end
-- a real click in the middle of a widget (the root's coordinates are the window's)
local function realClick(widget, done)
	local r = widget:getRect()
	realInput('click', string.format('%d %d', r.x + math.floor(r.width / 2), r.y + math.floor(r.height / 2)), done)
end
local function after(ms, fn)
	scheduleEvent(function()
		local ok, err = pcall(fn)
		if not ok then
			T.check(false, 'a step stopped: ' .. tostring(err))
			T.finish()
		end
	end, ms)
end

-- ---------------------------------------------------------------- the window, the console, the NPCs tab
-- a line's text as words: the markers and braces out, the window's wrapped rows (a line break and the row's indent)
-- joined with one space
local function plain(text)
	return ((text or ''):gsub('%[/?text%-event%]', ''):gsub('[\1{}]', ''):gsub('\n%s*', ' '))
end
local function window()
	return rootWidget:recursiveGetChildById('npcDialogWindow')
end
local function part(id)
	local w = window()
	local contents = w and w:getChildById('contentsPanel')
	return contents and contents:getChildById(id)
end
local function shown()
	local d = modules.game_npc_dialog
	return d ~= nil and d.isShown ~= nil and d.isShown() and window() ~= nil and window():isVisible()
end
local function title()
	local w = window()
	local label = w and w:getChildById('miniwindowTitle')
	return label and label:getText() or ''
end
local function lines()
	local history = part('history')
	local out = {}
	for _, line in ipairs(history and history:getChildren() or {}) do
		out[#out + 1] = { widget = line, text = plain(line:getText()) }
	end
	return out
end
local function lineWith(fragment, from)
	for i, line in ipairs(lines()) do
		if i > (from or 0) and line.text:find(fragment, 1, true) then
			return line, i
		end
	end
	return nil
end
-- the talk's newest line is in sight: not under the portrait (G3's live run of 19:16: the right panel had about 120
-- pixels left, and the portrait covered the newest lines)
local function newestInSight()
	local all = lines()
	local newest = all[#all] and all[#all].widget
	local portrait = part('portrait')
	if not newest or not portrait then
		return false, 'no line'
	end
	if not portrait:isVisible() then
		return true, 'the portrait hidden, the talk ' .. part('history'):getHeight() .. ' px'
	end
	local a, b = newest:getRect(), portrait:getRect()
	return a.y >= b.y + b.height or a.y + a.height <= b.y, string.format('the portrait shown, the newest line at %d-%d, the portrait %d-%d', a.y, a.y + a.height, b.y, b.y + b.height)
end
local function buttonWords()
	local panel = part('buttons')
	local words = {}
	for _, b in ipairs(panel and panel:getChildren() or {}) do
		words[#words + 1] = tostring(b.word)
	end
	return table.concat(words, ',')
end
local function buttonOf(word)
	local panel = part('buttons')
	for _, b in ipairs(panel and panel:getChildren() or {}) do
		if b.word == word then
			return b
		end
	end
	return nil
end
-- a widget has the keyboard: no window grabbed it (one that does takes every key), and the widget and every parent are
-- focused in their own parents, up to the root
local function hasKeyboard(widget)
	if g_ui.isKeyboardGrabbed() then
		return false
	end
	local w = widget
	while w and w:getParent() do
		if not w:isFocused() then
			return false
		end
		w = w:getParent()
	end
	return w == rootWidget
end
local function clickWord(line, word)
	-- (the line's text-event handler, as a click on the word calls it; the C++ hands it the word without its marker)
	signalcall(line.widget.onTextClick, line.widget, word)
end
local function console()
	return modules.game_console
end
local function npcTab()
	local c = console()
	return c and c.getTab and c.getTab('NPCs')
end
-- a line to the NPCs as the console's NPCs tab sends what is typed there (its sendMessage: the path real keys take)
local function typeIn(text)
	console().sendMessage(text, npcTab())
end
local function tabLines()
	local c, tab = console(), npcTab()
	if not tab then
		return {}
	end
	local panel = c.consoleTabBar:getTabPanel(tab)
	local buffer = panel and panel:getChildById('consoleBuffer')
	local out = {}
	for _, label in ipairs(buffer and buffer:getChildren() or {}) do
		out[#out + 1] = plain(label:getText())
	end
	return out
end
local function countIn(list, fragment)
	local n = 0
	for _, text in ipairs(list) do
		if text:find(fragment, 1, true) then
			n = n + 1
		end
	end
	return n
end
local function fromNpc(name, since)
	local list = {}
	for i = since + 1, #talks do
		if talks[i].name == name then
			list[#list + 1] = talks[i]
		end
	end
	return list
end
local function trading()
	local trade = modules.game_npctrade
	return trade ~= nil and trade.isTrading ~= nil and trade.isTrading() == true
end
local STAMP = '^%d%d:%d%d '

-- the five parts of Daniel's question to "curse", as the client got them (texts without braces)
local curseParts
local function partsSince(mark)
	local list = fromNpc(DANIEL, mark)
	local texts = {}
	for _, p in ipairs(list) do
		texts[#texts + 1] = plain(p.text)
	end
	return list, texts
end
local function first24(text)
	return text:sub(1, 24)
end

-- ---------------------------------------------------------------- the server's welcome
-- A character's first login gets the server's welcome window (data/scripts/creaturescripts/player/tibiaot_welcome.lua),
-- again at each login until it is answered, and while it is open it takes every key (game_modaldialog grabs the
-- keyboard). A player answers it first: Escape does what "Let's go!" does, and the answer opens Customise Character
-- (TibiaOTWelcome.finish), which Escape closes. (Talk Tester never answered it, so it came at every run: the runs of
-- 2026-10-16 19:16-19:50 typed into it. Answered once, it stays answered.)
local function modalShown()
	local modal = rootWidget:recursiveGetChildById('modalDialog')
	return modal ~= nil and modal:isVisible() and modal or nil
end
local function outfitShown()
	for _, child in ipairs(rootWidget:getChildren()) do
		if child:isVisible() and child:getText() == 'Customise Character' then
			return child
		end
	end
	return nil
end
local function closeOutfit()
	T.waitFor(function() return outfitShown() ~= nil end, 3, function(open)
		if not open then
			return T.nextStep()
		end
		realInput('key', 'escape', function()
			T.waitFor(function() return outfitShown() == nil end, 5, function(gone)
				T.check(gone, 'Escape closes Customise Character, which the answer opened')
				T.nextStep()
			end)
		end)
	end)
end
add(function()
	T.waitFor(function() return modalShown() ~= nil end, 5, function(open)
		if not open then
			T.log('NOTE no window from the server at the login')
			return T.nextStep()
		end
		T.log('NOTE the server\'s window at the login: "' .. tostring(modalShown():getText()) .. '"')
		realInput('key', 'escape', function()
			T.waitFor(function() return modalShown() == nil and not g_ui.isKeyboardGrabbed() end, 5, function(gone)
				T.check(gone, 'Escape answers the server\'s window at the login, and the keys are the game\'s again')
				closeOutfit()
			end)
		end)
	end)
end)

-- ---------------------------------------------------------------- A. no reveal
add(function()
	T.waitFor(function() return scene.ready ~= nil end, 150, function(ok)
		if not T.check(ok, 'the server put the character beside ' .. DANIEL .. ' ("[talk-scene] ready")') then
			return T.finish()
		end
		T.check(not shown(), 'no window before the greeting')
		T.nextStep()
	end)
end)
local tabBefore
add(function()
	pcall(modules.client_options.setOption, 'npcRevealPace', 0)
	pcall(modules.client_options.setOption, 'showNpcDialogWindow', true)
	tabBefore = console().consoleTabBar:getCurrentTab()
	local before = #talks
	g_game.talk('hi')
	T.waitFor(function() return shown() and lineWith('Greetings and Banor with you') ~= nil end, 8, function(ok)
		T.check(ok, '"hi": the window opens with his greeting')
		T.check(title() == DANIEL, 'its title: the NPC\'s name (' .. title() .. ')')
		local all = lines()
		T.check(#all >= 2 and all[1].text:match(STAMP .. 'Talking to ' .. DANIEL .. '$') ~= nil, 'its first line: "HH:MM Talking to ' .. DANIEL .. '" (' .. tostring(all[1] and all[1].text) .. ')')
		local greet = lineWith('Greetings and Banor with you')
		T.check(greet ~= nil and greet.text:match(STAMP .. DANIEL .. ': Greetings and Banor with you, ' .. cfg.character .. '!$') ~= nil,
			'his greeting: "HH:MM ' .. DANIEL .. ': ..." (' .. tostring(greet and greet.text) .. ')')
		T.check(buttonWords() == 'yes,no,bye,sail', 'his buttons: yes, no, bye, sail (' .. buttonWords() .. ')')
		local inSight, how = newestInSight()
		T.check(inSight, 'his greeting in sight, not under the portrait (' .. how .. ')')
		T.check(not trading(), 'the trade window stays shut at a greeting')
		-- (typing stays in the console's NPCs tab, as on 15.11: it comes to the front at his greeting)
		T.check(console().consoleTabBar:getCurrentTab() == npcTab() and npcTab() ~= tabBefore, 'the NPCs tab came to the front, as on 15.11: what is typed goes to him')
		T.check(#fromNpc(DANIEL, before) >= 1 and countIn(tabLines(), 'Greetings and Banor with you') >= 1, 'the console has his greeting too')
		local w = window()
		T.check(w ~= nil and w:getParent() ~= nil and w:getParent():getClassName() == 'UIMiniWindowContainer', 'the window is in a side panel')
		T.nextStep()
	end)
end)
-- after "job" and Enter: the player's line in the window and the console, his answer, a click on a word in it
local function afterJob(typed, entered, count)
	T.check(typed and entered, 'the runner typed "job" and Enter into the client\'s window')
	T.check(console().consoleTextEdit:getText() == '', 'the console\'s line is empty after Enter')
	T.waitFor(function() return lineWith('I am the governor of this isle', count) ~= nil end, 6, function(ok)
		local mine, at = lineWith(cfg.character .. ': job', count)
		local answer, at2 = lineWith('I am the governor of this isle', count)
		local seen = {}
		for i = count + 1, #lines() do
			seen[#seen + 1] = lines()[i].text
		end
		T.check(ok and mine ~= nil and mine.text:match(STAMP) ~= nil and at < at2, '"job" typed in: the player\'s line, then his answer (' .. tostring(mine and mine.text) .. '; the window\'s new lines: ' .. table.concat(seen, ' | ') .. ')')
		-- (the console writes the level after the name: "Talk Tester [8]: job")
		local inTab = countIn(tabLines(), ': job')
		local default = console().consoleTabBar:getTab('Local Chat') or console().consoleTabBar:getTab('Default')
		local inDefault = 0
		if default then
			local buffer = console().consoleTabBar:getTabPanel(default):getChildById('consoleBuffer')
			for _, label in ipairs(buffer and buffer:getChildren() or {}) do
				if plain(label:getText()):find(': job', 1, true) then
					inDefault = inDefault + 1
				end
			end
		end
		T.check(inTab == 1 and inDefault == 0, 'the console has the player\'s line once, in the NPCs tab (' .. inTab .. '; in Local Chat ' .. inDefault .. ')')
		if not answer then
			return T.nextStep()
		end
		local count2 = #lines()
		clickWord(answer, 'Edron')
		T.waitFor(function() return lineWith(cfg.character .. ': Edron', count2) ~= nil and #fromNpc(DANIEL, #talks - 1) >= 1 and #lines() >= count2 + 2 end, 6, function(ok2)
			T.check(ok2, 'a click on "Edron" in his answer says the word, and he answers it')
			T.nextStep()
		end)
	end)
end
add(function()
	local count = #lines()
	-- real keys, as a player types them into the console: a click on its line first, as a player does
	realClick(console().consoleTextEdit, function()
		T.check(console().isChatEnabled() and hasKeyboard(console().consoleTextEdit), 'a click on the console\'s line: it has the keyboard (every parent focused up to the root)')
		local current = console().consoleTabBar:getCurrentTab()
		T.check(current == npcTab(), 'the NPCs tab is still in front before typing (' .. tostring(current and current:getText()) .. ')')
		realInput('type', hex('job'), function(typed)
			-- (the keys' way: every focused child from the root down)
			local chain, widget = {}, rootWidget
			while widget and #chain < 20 do
				chain[#chain + 1] = widget:getId()
				widget = widget:getFocusedChild()
			end
			-- (the client handles the keys in its next frames: they are queued)
			T.waitFor(function() return console().consoleTextEdit:getText() == 'job' end, 2, function(inLine)
				-- (a window that grabs the keyboard takes the keys whatever has the focus: the server's welcome did, the runs
				-- of 2026-10-16 19:16-19:50, until the test answered it)
				T.check(inLine, 'the typed word is in the console\'s line before Enter ("' .. console().consoleTextEdit:getText() .. '"; focus ' .. table.concat(chain, ' > ') .. '; keyboard grabbed: ' .. tostring(g_ui.isKeyboardGrabbed()) .. ')')
				realInput('key', 'enter', function(entered)
					afterJob(typed, entered, count)
				end)
			end)
		end)
	end)
end)
local mark, markStatic, markHeard
add(function()
	mark, markStatic, markHeard = #talks, #statics, #heard
	typeIn('curse')
	after(4000, function()
		local list, texts = partsSince(mark)
		curseParts = texts
		T.check(#list == 5, '"curse": five parts within 4 s (' .. #list .. ')')
		local missing = 0
		for _, text in ipairs(texts) do
			if not lineWith(first24(text)) or countIn(tabLines(), first24(text)) < 1 then
				missing = missing + 1
			end
		end
		T.check(#texts == 5 and missing == 0, 'no reveal: all five in the window and the console at once (' .. missing .. ' missing)')
		local heads = 0
		for i = markStatic + 1, #statics do
			if #texts > 0 and plain(statics[i].text):find(first24(texts[1]), 1, true) then
				heads = heads + 1
			end
		end
		T.check(heads == 1, 'over his head the first part at once (' .. heads .. ')')
		-- (the second part is due 1 s + 3 s + 4 s per 256 letters of the first after it: wait until then and a little more)
		local due = #list > 0 and (4000 + math.floor(4000 * #list[1].text / 256)) or 0
		after(math.max(1000, due - 4000 + 1000 + 1500), function()
			local firstAt, secondAt
			for i = markStatic + 1, #statics do
				local s = plain(statics[i].text)
				if #texts >= 2 and s:find(first24(texts[1]), 1, true) and not firstAt then
					firstAt = statics[i].at
				elseif #texts >= 2 and s:find(first24(texts[2]), 1, true) and not secondAt then
					secondAt = statics[i].at
				end
			end
			local wantGap = #texts >= 1 and (4000 + math.floor(4000 * #list[1].text / 256)) or 0
			local gap = (firstAt and secondAt) and (secondAt - firstAt) or -1
			T.check(gap >= wantGap - 100 and gap <= wantGap + 600, 'over his head the second part ' .. gap .. ' ms after the first (CipSoft: ' .. wantGap .. ' ms)')
			g_app.doScreenshot('npcwin_daniel.png')
			local noButton = buttonOf('no')
			if not T.check(noButton ~= nil, 'his "no" button is there') then
				return T.finish()
			end
			-- a real click on the button
			realClick(noButton, function(clicked)
				after(2500, function()
					T.check(clicked and lineWith(cfg.character .. ': no') ~= nil, 'a real click on "no": the button\'s word in the window')
					-- (his "no" starts his keywords over: the talk goes on, and the window with it: G3's review)
					T.check(shown() and buttonWords() == 'yes,no,bye,sail', 'after "no" the window stays open with his buttons')
					local byeButton = buttonOf('bye')
					if not byeButton then
						T.check(false, 'his "bye" button is there')
						return T.nextStep()
					end
					realClick(byeButton, function(clicked2)
						T.waitFor(function() return not shown() end, 6, function(ok)
							T.check(clicked2 and ok, 'a real click on "bye": the window shuts')
							T.check(#lines() == 0, '... and is empty')
							-- (his farewell comes about 1 s after the window shut; the clicks in the window left the keyboard with the
							-- console, as a click in any side window: G3's second review)
							after(2500, function()
								T.check(countIn(tabLines(), 'PRAISE TO BANOR!') >= 1, 'his farewell in the console')
								T.check(console().isChatEnabled() and hasKeyboard(console().consoleTextEdit), 'the console\'s line still has the keyboard after the clicks in the window')
								T.nextStep()
							end)
						end)
					end)
				end)
			end)
		end)
	end)
end)

-- ---------------------------------------------------------------- B. the reveal, every 2 s
add(function()
	modules.client_options.setOption('npcRevealPace', 2)
	g_game.talk('hi')
	T.waitFor(function() return shown() and lineWith('Greetings and Banor with you') ~= nil end, 8, function(ok)
		T.check(ok, 'the reveal: "hi" opens the window again')
		mark, markStatic, markHeard = #talks, #statics, #heard
		-- (the console's lines from here on: part A's answer to "curse" is in it already)
		local tabMark = #tabLines()
		local function newTabLines()
			local all, out = tabLines(), {}
			for i = tabMark + 1, #all do
				out[#out + 1] = all[i]
			end
			return out
		end
		typeIn('curse')
		T.waitFor(function() return #fromNpc(DANIEL, mark) >= 5 end, 5, function(ok2)
			T.check(ok2, 'the reveal: the five parts arrived')
			local _, texts = partsSince(mark)
			local center = modules.game_textmessage.messagesPanel:recursiveGetChildById('middleCenterLabel')
			after(500, function()
				local inWindow, inTab = 0, 0
				for _, text in ipairs(texts) do
					if lineWith(first24(text)) then
						inWindow = inWindow + 1
					end
					inTab = inTab + math.min(1, countIn(newTabLines(), first24(text)))
				end
				-- (the first part came about 0.5 s ago: only it shows)
				T.check(inWindow == 1 and inTab == 1, 'the reveal: the first part only, in the window and the console (' .. inWindow .. ', ' .. inTab .. ')')
				modules.game_textmessage.displayMessage(MessageModes.Game, '[g3] held message')
				T.check(center == nil or center:getText() ~= '[g3] held message', 'the reveal: an event message waits')
				after(2000, function()
					local n = 0
					for _, text in ipairs(texts) do
						if lineWith(first24(text)) then
							n = n + 1
						end
					end
					T.check(n == 2, 'the reveal: two parts 2 s later (' .. n .. ')')
					local heads = 0
					for i = markStatic + 1, #statics do
						for _, text in ipairs(texts) do
							if plain(statics[i].text):find(first24(text), 1, true) then
								heads = heads + 1
								break
							end
						end
					end
					T.check(heads == 2, 'the reveal: over his head the same two (' .. heads .. ')')
					local count = #lines()
					typeIn('no')
					local all = lines()
					local order, okOrder = {}, true
					for i = count + 1, #all do
						order[#order + 1] = all[i].text
					end
					-- the three held parts, then the player's "no"
					for i = 3, 5 do
						if not (order[i - 2] and order[i - 2]:find(first24(texts[i]), 1, true)) then
							okOrder = false
						end
					end
					T.check(okOrder and #order >= 4 and order[4]:find(cfg.character .. ': no', 1, true) ~= nil,
						'the reveal: "no" shows the three held parts at once, then the "no" (' .. #order .. ' lines)')
					T.check(center == nil or center:getText() == '[g3] held message', 'the reveal: the event message shows after the last part')
					local inTab = 0
					for _, text in ipairs(texts) do
						inTab = inTab + countIn(tabLines(), first24(text))
					end
					T.check(inTab == 10, 'the console has the two answers\' parts once each (' .. inTab .. ' of 10)')
					after(2500, function()
						modules.client_options.setOption('npcRevealPace', 0)
						typeIn('bye')
						T.waitFor(function() return not shown() end, 6, function(ok3)
							T.check(ok3, 'the reveal: "bye" shuts the window')
							T.nextStep()
						end)
					end)
				end)
			end)
		end)
	end)
end)

-- ---------------------------------------------------------------- C. walking off
local DIR = { north = North, south = South }
local function walk(direction, count, done)
	local left = count
	local function stepOnce(tries)
		local player = g_game.getLocalPlayer()
		if left <= 0 then
			return done(true)
		end
		if tries > 30 then
			return done(false)
		end
		local from = player:getPosition()
		g_game.walk(direction)
		scheduleEvent(function()
			local now = g_game.getLocalPlayer():getPosition()
			if now.x ~= from.x or now.y ~= from.y then
				left = left - 1
				stepOnce(0)
			else
				stepOnce(tries + 1)
			end
		end, 450)
	end
	stepOnce(0)
end
-- how far (in squares, the larger of the two ways) the character is from an NPC it sees, nil if it sees none of that name
local function distanceTo(name)
	local player = g_game.getLocalPlayer()
	local here = player:getPosition()
	for _, creature in ipairs(g_map.getSpectators(here, false) or {}) do
		if creature:getName() == name then
			local there = creature:getPosition()
			return math.max(math.abs(there.x - here.x), math.abs(there.y - here.y))
		end
	end
	return nil
end
-- steps one way until the character is beyond the NPC's talk range (Canary's 4 squares) or the scene's six free squares
-- are used: Daniel walks up to 2 squares around his spawn, so five steps could leave him 3 squares away (run 4, 19:27)
local function walkAway(direction, name, done)
	local steps = 0
	local function next()
		local d = distanceTo(name)
		if (d == nil or d > 4) or steps >= 6 then
			return done(steps, d)
		end
		walk(direction, 1, function(walked)
			if not walked then
				return done(steps, distanceTo(name))
			end
			steps = steps + 1
			next()
		end)
	end
	next()
end
local homeSpot
add(function()
	homeSpot = g_game.getLocalPlayer():getPosition()
	g_game.talk('hi')
	T.waitFor(function() return shown() end, 8, function(ok)
		T.check(ok, 'walking off: "hi" opens the window')
		local way = DIR[scene.ready]
		walkAway(way, DANIEL, function(steps, d)
			T.check(d == nil or d > 4, string.format('%d steps %s: %s squares from %s', steps, tostring(scene.ready), tostring(d), DANIEL))
			T.waitFor(function() return not shown() end, 6, function(ok2)
				T.check(ok2, 'walking off: the server ends the talk and the window shuts')
				walk(way == North and South or North, steps, function(back)
					local p = g_game.getLocalPlayer():getPosition()
					T.check(back and p.x == homeSpot.x and p.y == homeSpot.y, 'back on the square')
					T.nextStep()
				end)
			end)
		end)
	end)
end)

-- ---------------------------------------------------------------- D. two NPCs
local function askScene(word, done)
	scene[word] = nil
	g_game.turn(West)
	T.waitFor(function() return scene[word] ~= nil end, 15, function(ok)
		g_game.turn(North)
		done(ok)
	end)
end
add(function()
	askScene('ebenizer', function(ok)
		if not T.check(ok, 'the server brought Ebenizer ("[talk-scene] ebenizer")') then
			return T.finish()
		end
		after(1500, function()
			g_game.talk('hi')
			T.waitFor(function() return shown() and lineWith('Bank business, perhaps?') ~= nil and lineWith('Greetings and Banor with you') ~= nil end, 8, function(ok2)
				T.check(ok2, 'two NPCs: one "hi", both greetings in the window')
				local headers = {}
				for _, line in ipairs(lines()) do
					local who = line.text:match(STAMP .. 'Talking to (.+)$')
					if who then
						headers[#headers + 1] = who
					end
				end
				T.check(#headers == 2 and headers[1] ~= headers[2], 'two NPCs: a "Talking to" line each (' .. table.concat(headers, ', ') .. ')')
				local last = headers[#headers]
				T.check(title() == last, 'two NPCs: the title is the NPC the server names last (' .. title() .. ')')
				local want = last == EBENIZER and 'yes,no,bye,deposit all,withdraw,balance' or 'yes,no,bye,sail'
				T.check(buttonWords() == want, 'two NPCs: that NPC\'s buttons (' .. buttonWords() .. ')')
				local inSight, how = newestInSight()
				T.check(inSight, 'two NPCs: the newest line in sight with two rows of buttons (' .. how .. ')')
				g_app.doScreenshot('npcwin_two.png')
				typeIn('bye')
				T.waitFor(function() return not shown() end, 8, function(ok3)
					T.check(ok3, 'two NPCs: "bye", both said farewell, the window shuts')
					T.nextStep()
				end)
			end)
		end)
	end)
end)

-- ---------------------------------------------------------------- E. the trade from the window
add(function()
	askScene('chrystal', function(ok)
		if not T.check(ok, 'the server put the character beside Chrystal ("[talk-scene] chrystal")') then
			return T.finish()
		end
		after(1500, function()
			g_game.talk('hi')
			T.waitFor(function() return shown() and title() == CHRYSTAL end, 8, function(ok2)
				T.check(ok2, 'Chrystal: the window opens')
				T.check(buttonWords() == 'yes,no,bye,trade', 'her buttons: yes, no, bye, trade (' .. buttonWords() .. ')')
				T.check(not trading(), 'the trade window stays shut at her greeting')
				local tradeButton = buttonOf('trade')
				if not T.check(tradeButton ~= nil, 'her "trade" button is there') then
					return T.nextStep()
				end
				-- a real click on it
				realClick(tradeButton, function() end)
				T.waitFor(function() return trading() and #(modules.game_npctrade.getBuyItems() or {}) > 0 end, 8, function(ok3)
					T.check(ok3, 'a real click on her "trade" button opens the trade window with her goods')
					local label
					for _, entry in ipairs(modules.game_npctrade.getBuyItems() or {}) do
						local item = entry[1] or entry.ptr or entry.item
						if item and item.getId and item:getId() == 3507 then
							label = item
						end
					end
					T.check(label ~= nil, 'a label in her goods')
					inTrade = true
					-- (a second later, as a player's click: the purchase as the trade window's own Buy sends it)
					after(1000, function()
						local gold = g_game.getLocalPlayer():getTotalMoney()
						if label then
							g_game.buyItem(label, 1, false, false)
						end
						T.waitFor(function() return g_game.getLocalPlayer():getTotalMoney() == gold - 1 end, 6, function(ok4)
							inTrade = false
							T.check(ok4, 'a label bought from the window\'s trade: 1 gold less (' .. tostring(g_game.getLocalPlayer():getTotalMoney()) .. ', was ' .. tostring(gold) .. ')')
							-- (a second later: Canary refuses a word to an NPC within 250 ms of a purchase, "You are exhausted.")
							after(1000, function()
								typeIn('bye')
								T.waitFor(function() return not shown() and not trading() end, 8, function(ok5)
									T.check(ok5, '"bye": the window and the trade window shut')
									T.nextStep()
								end)
							end)
						end)
					end)
				end)
			end)
		end)
	end)
end)
add(function()
	askScene('done', function(ok)
		T.check(ok, 'the server put everything back ("[talk-scene] done")')
		-- (the scene's count of the trade, before it put it back: labels bought, gold spent)
		T.check(scene.done == '1 1', 'the server counts the purchase: one label more, 1 gold less (' .. tostring(scene.done) .. ')')
		T.check(g_game.isOnline(), 'the client is still in the game')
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

-- ---------------------------------------------------------------- the login (by script: the window is what is tested)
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
local function onLine(name, mode, text)
	heard[#heard + 1] = { name = name, mode = mode, text = text, at = g_clock.millis() }
end
local handlers = {
	onGameStart = function()
		if started then
			return
		end
		started = true
		T.log('NOTE entered the world')
		local c = console()
		if c and c.addNpcLineListener then
			c.addNpcLineListener(onLine)
		end
		scheduleEvent(T.nextStep, 2000)
	end,
	onTalk = function(name, level, mode, text, channelId, pos)
		talks[#talks + 1] = { name = name, mode = mode, text = text, at = g_clock.millis() }
	end,
	onTextMessage = function(mode, message)
		local text = type(message) == 'string' and message or ''
		local word, rest = text:match('^%[talk%-scene%] (%a+)%s*(.-)%s*$')
		if word then
			scene[word] = rest
			T.log('NOTE the server said ' .. word .. ' ' .. rest)
		elseif inTrade then
			-- (during the trade: what the server answers a purchase, for the log)
			T.log('NOTE during the trade the server said (mode ' .. tostring(mode) .. '): ' .. text)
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
	local c = console()
	if c and c.removeNpcLineListener then
		c.removeNpcLineListener(onLine)
	end
	if realAddStaticText then
		g_map.addStaticText = realAddStaticText
	end
end
