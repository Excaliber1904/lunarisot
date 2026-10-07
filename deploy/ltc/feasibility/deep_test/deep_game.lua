-- The deep check, part 2 (phase "game"): in the game on server 1, every input real. deep_login.lua signed in; here the
-- character enters, chats (Local Chat, an NPC, a private chat, a party), uses the game's windows and hotkeys, logs out
-- and in again at the Thais depot (the Market), and the client is closed with its window's close button (deep_restart.lua
-- then checks what was kept). The runner's "scene ltc_deep_party" makes Bot Tester 7 join when it is invited.
local T = DeepTest
if not T or not T.active or T.PHASE ~= 'game' then
	return
end
local S = function() return LunarisScreen end
local function chars(id)
	return S().find('chars', id)
end
local console = function() return modules.game_console end
local FIRST = T.NAMES[1]

-- the lines a console tab shows, oldest first
local function tabLines(name)
	local c = console()
	local tab = c and c.getTab(name)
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
local function tabHas(name, words)
	for _, line in ipairs(tabLines(name)) do
		if line:find(words, 1, true) then
			return true
		end
	end
	return false
end
local function currentTab()
	local c = console()
	local tab = c and c.getCurrentTab()
	return tab and tab:getText() or ''
end
local function textEdit()
	return console() and console().consoleTextEdit
end
-- the keys go to the console's line (it and every part above it focused)
local function keysInConsole()
	return T.keysReach(textEdit())
end
-- a map square's place in the window, found with the map's own point -> square (the map may be letterboxed)
local function mapPoint(pos)
	local map = modules.game_interface.getMapPanel()
	if not map then
		return nil
	end
	local r = map:getRect()
	local cy = r.y + math.floor(r.height / 2)
	local xs = {}
	for x = r.x + 1, r.x + r.width - 2, 2 do
		local p = map:getPosition({ x = x, y = cy })
		if p and p.x == pos.x then
			xs[#xs + 1] = x
		end
	end
	if #xs == 0 then
		return nil
	end
	local mx = math.floor((xs[1] + xs[#xs]) / 2)
	local ys = {}
	for y = r.y + 1, r.y + r.height - 2, 2 do
		local p = map:getPosition({ x = mx, y = y })
		if p and p.y == pos.y and p.z == pos.z then
			ys[#ys + 1] = y
		end
	end
	if #ys == 0 then
		return nil
	end
	return T.point(mx, math.floor((ys[1] + ys[#ys]) / 2))
end
local function creatureNamed(name)
	local player = g_game.getLocalPlayer()
	if not player then
		return nil
	end
	for _, creature in ipairs(g_map.getSpectators(player:getPosition(), false)) do
		if creature:getName() == name then
			return creature
		end
	end
	return nil
end
T.tabLines, T.tabHas, T.mapPoint, T.creatureNamed, T.keysInConsole = tabLines, tabHas, mapPoint, creatureNamed, keysInConsole
-- types a line into the console and sends it with Enter
local function say(words, test, seconds, text)
	T.add(function()
		T.act('type', T.hex(words), function() return textEdit():getText() == words end, 5, text .. ': typed')
	end)
	T.add(function()
		T.act('key', 'enter', test, seconds or 5, text)
	end)
end

-- 9. the server scene (Bot Tester 7 joins when invited), then into the game with the first character
T.add(function()
	T.request('scene', 'ltc_deep_party 320', function(ok)
		T.check(ok, 'the runner started the server scene (GOD runs ltc_deep_party)')
		T.nextStep()
	end)
end)
T.add(function()
	local row = T.rowOf(FIRST)
	if not T.check(row ~= nil, 'the first character has its row') then
		T.finish()
		return
	end
	T.act('click', T.middle(row), function() return T.chosenName() == FIRST end, 3, 'a click chooses ' .. FIRST)
end)
T.add(function()
	T.act('key', 'enter', function()
		return g_game.isOnline() and g_game.getLocalPlayer() ~= nil and modules.game_interface.getMapPanel():isVisible()
	end, 30, 'Enter: in the game with ' .. FIRST)
end)
T.add(function()
	-- (a moment for the map, the console and the windows the server opens)
	scheduleEvent(T.nextStep, 3000)
end)
T.addShot('g1-in-game')

-- 9b. a new character's first login: the server's welcome (a dialog with the keys) comes first and alone; Enter on it
-- ("Let's go!") opens Customise Character, which a player closes with Cancel. Before (client chat 2 fixed it,
-- 2026-10-07; deploy/tests/first_login_order.lua) both came at once, the welcome over Customise Character
T.addFirstLoginSteps(true)

-- 10. the keys go to the console at once; Local Chat
T.add(function()
	T.check(keysInConsole(), 'in the game the keys go to the chat line (' .. T.chain() .. ')')
	T.check(currentTab() == 'Local Chat', 'Local Chat is the open tab ("' .. currentTab() .. '")')
	T.nextStep()
end)
local localWords = 'deep local ' .. T.RUNWORD
say(localWords, function() return tabHas('Local Chat', localWords) and textEdit():getText() == '' end, 5,
	'Enter says it in Local Chat: the server sends it back, the line is empty again')

-- 11. an NPC: Quentin stands beside the temple's start
say('hi', function() return tabHas('NPCs', 'Welcome, young') end, 8, '"hi" to Quentin: his greeting in the NPCs tab')
T.add(function()
	T.log('NOTE the NPCs tab: ' .. table.concat(tabLines('NPCs'), ' | '))
	if currentTab() == 'NPCs' then
		T.check(true, 'the NPCs tab is the open one (typing goes to the NPC)')
		T.nextStep()
		return
	end
	-- (a player clicks the tab)
	local tab = console().getTab('NPCs')
	T.act('click', T.middle(tab), function() return currentTab() == 'NPCs' end, 3, 'a click on the NPCs tab opens it')
end)
T.add(function()
	T.check(keysInConsole(), 'the keys are still in the chat line (' .. T.chain() .. ')')
	T.nextStep()
end)
say('name', function() return tabHas('NPCs', 'My name is Quentin.') end, 8, '"name" in the NPCs tab: Quentin answers there ("My name is Quentin.")')
say('bye', function() return tabHas('NPCs', 'May the gods bless you') end, 8, '"bye": Quentin says goodbye')
T.addShot('g2-npc')

-- 12. a private chat with Bot Tester 7: the console's "open channel" button, the name typed, Enter
T.add(function()
	local button = console().consolePanel and console().consolePanel:recursiveGetChildById('channelsButton')
		or rootWidget:recursiveGetChildById('channelsButton')
	if not T.check(button ~= nil, 'the console has its channels button') then
		T.nextStep()
		return
	end
	T.act('click', T.middle(button), function()
		local w = rootWidget:recursiveGetChildById('channelsWindow')
		return w ~= nil and w:isVisible()
	end, 5, 'the channels button opens "Open Channel"')
end)
T.add(function()
	local field = rootWidget:recursiveGetChildById('openPrivateChannelWith')
	T.check(T.keysReach(field), 'the keys go to its private channel field (' .. T.chain() .. ')')
	T.act('type', T.hex(T.OTHER), function() return field:getText() == T.OTHER end, 5, 'the other player\'s name typed')
end)
T.add(function()
	T.act('key', 'enter', function() return console().getTab(T.OTHER) ~= nil and currentTab() == T.OTHER end, 5,
		'Enter opens a private tab with ' .. T.OTHER)
end)
local privateWords = 'deep private ' .. T.RUNWORD
local serverLogBefore
T.add(function()
	serverLogBefore = #tabLines('Server Log')
	T.check(keysInConsole(), 'the keys are back in the chat line (' .. T.chain() .. ')')
	T.nextStep()
end)
say(privateWords, function() return tabHas(T.OTHER, privateWords) end, 5, 'the message shows in the private tab')
T.add(function()
	-- (the server answers a message to nobody with "A player with this name is not online.")
	scheduleEvent(function()
		local refused = false
		for i = serverLogBefore + 1, #tabLines('Server Log') do
			if tabLines('Server Log')[i]:find('not online', 1, true) then
				refused = true
			end
		end
		T.check(not refused and not tabHas('Local Chat', 'not online'), 'the server took it (no "not online")')
		T.nextStep()
	end, 1500)
end)
T.addShot('g3-private')

-- 12b. Report Player from Bot Tester 7's right-click menu: a reason chosen, a note typed, then Cancel (nothing sent)
local function reportWindow()
	local w = rootWidget:recursiveGetChildById('lunarisReportWindow')
	return w and w:isVisible() and w or nil
end
T.add(function()
	local other = creatureNamed(T.OTHER)
	local point = other and mapPoint(other:getPosition())
	if not T.check(point ~= nil, T.OTHER .. ' is in sight for Report Player') then
		T.nextStep()
		return
	end
	T.act('rclick', point, function() return T.menuItem('Report Player') ~= nil end, 3, 'a right-click on ' .. T.OTHER .. ' shows "Report Player"')
end)
T.add(function()
	local item = T.menuItem('Report Player')
	if not item then
		T.request('key', 'escape', function() T.nextStep() end)
		return
	end
	T.act('click', T.middle(item), function() return reportWindow() ~= nil end, 5, '"Report Player" opens its window')
end)
T.add(function()
	local reason = reportWindow():recursiveGetChildById('reason_other')
	T.act('click', T.middle(reason), function() return reason:isChecked() end, 3, 'a click chooses "Something else"')
end)
T.add(function()
	local note = reportWindow():recursiveGetChildById('note')
	T.act('click', T.middle(note), function() return T.keysReach(note) end, 3, 'a click into the note: the keys go there')
end)
T.add(function()
	local note = reportWindow():recursiveGetChildById('note')
	T.act('type', T.hex('deep check'), function() return note:getText() == 'deep check' end, 3, 'the note typed')
end)
T.addShot('g3b-report-player')
T.add(function()
	T.act('click', T.middle(reportWindow():recursiveGetChildById('cancelButton')), function() return reportWindow() == nil end, 3,
		'Cancel closes it (nothing sent)')
end)

-- 13. a party: Bot Tester 7 right-clicked on the map, "Invite to Party"; the scene makes it join; the Party channel
T.add(function()
	local other = creatureNamed(T.OTHER)
	local point = other and mapPoint(other:getPosition())
	if not T.check(point ~= nil, T.OTHER .. ' is in sight on the map') then
		T.nextStep()
		return
	end
	T.act('rclick', point, function() return T.menuItem('Invite to Party') ~= nil end, 3, 'a right-click on ' .. T.OTHER .. ' shows "Invite to Party"')
end)
T.add(function()
	local item = T.menuItem('Invite to Party')
	if not item then
		T.request('key', 'escape', function() T.nextStep() end)
		return
	end
	T.act('click', T.middle(item), function()
		local other = creatureNamed(T.OTHER)
		return g_game.getLocalPlayer():isPartyLeader() and other ~= nil and other:isPartyMember()
	end, 15, '"Invite to Party": ' .. T.OTHER .. ' joins, the character leads the party')
end)
T.add(function()
	local button = rootWidget:recursiveGetChildById('channelsButton')
	T.act('click', T.middle(button), function()
		local list = rootWidget:recursiveGetChildById('channelList')
		if not list then
			return false
		end
		for _, entry in ipairs(list:getChildren()) do
			if entry:getText() == 'Party' then
				return true
			end
		end
		return false
	end, 5, '"Open Channel" lists the Party channel')
end)
T.add(function()
	local entry
	local list = rootWidget:recursiveGetChildById('channelList')
	for _, child in ipairs(list and list:getChildren() or {}) do
		if child:getText() == 'Party' then
			entry = child
		end
	end
	if not entry then
		-- (no Party channel listed: the window closed with Escape, the party steps go on without it)
		T.request('key', 'escape', function() T.nextStep() end)
		return
	end
	T.act('click', T.middle(entry), function() return entry:isFocused() end, 3, 'a click chooses Party')
end)
T.add(function()
	local open = rootWidget:recursiveGetChildById('buttonOpen')
	if not T.check(open ~= nil and open:isVisible(), '"Open Channel" is still open with its Open button') then
		T.nextStep()
		return
	end
	T.act('click', T.middle(open), function() return console().getTab('Party') ~= nil and currentTab() == 'Party' end, 5,
		'Open: the Party tab opens')
end)
local partyWords = 'deep party ' .. T.RUNWORD
say(partyWords, function() return tabHas('Party', partyWords) end, 5, 'the message shows in the Party tab (the server sends it back)')
T.addShot('g4-party')
T.add(function()
	-- leave: a right-click on the character itself
	local point = mapPoint(g_game.getLocalPlayer():getPosition())
	T.act('rclick', point, function() return T.menuItem('Leave Party') ~= nil end, 3, 'a right-click on the character shows "Leave Party"')
end)
T.add(function()
	local item = T.menuItem('Leave Party')
	if not item then
		T.request('key', 'escape', function() T.nextStep() end)
		return
	end
	T.act('click', T.middle(item), function() return not g_game.getLocalPlayer():isPartyMember() end, 8, '"Leave Party": out of the party')
end)
T.add(function()
	-- back to Local Chat for what follows (a click on its tab)
	local tab = console().getTab('Local Chat')
	T.act('click', T.middle(tab), function() return currentTab() == 'Local Chat' end, 3, 'a click on Local Chat opens it again')
end)

-- 14. the game's windows from their buttons on the main panel (top right), each closed again with its own button
local function mainPanel()
	local mp = modules.game_mainpanel
	return mp and mp.optionsController and mp.optionsController.ui
end
local function mainButton(id)
	local ui = mainPanel()
	return ui and ui:recursiveGetChildById(id)
end
T.mainButton = mainButton
-- the first shown widget below `root` that passes test(widget)
local function findIn(root, test)
	if not root then
		return nil
	end
	local found
	local function walk(w)
		if found or not w:isVisible() then
			return
		end
		if test(w) then
			found = w
			return
		end
		for _, c in ipairs(w:getChildren()) do
			walk(c)
		end
	end
	walk(root)
	return found
end
local function byText(root, text)
	return findIn(root, function(w) return w.getText and w:getText() == text end)
end
local function textEditIn(root)
	return findIn(root, function(w) return w:getClassName() == 'UITextEdit' and w:isEnabled() and not w:isPhantom() end)
end
T.findIn, T.byText = findIn, byText
local function openStep(buttonId, title, openTest, seconds)
	T.add(function()
		local button = mainButton(buttonId)
		if not T.check(button ~= nil and button:isVisible(), title .. ': its button is on the main panel') then
			T.nextStep()
			return
		end
		T.act('click', T.middle(button), openTest, seconds or 8, 'a click on its button opens ' .. title)
	end)
end
local function closeStep(title, closerFn, closedTest)
	T.add(function()
		local closer = closerFn()
		if not closer then
			T.check(false, title .. ': its close button was not found')
			T.request('key', 'escape', function() T.nextStep() end)
			return
		end
		T.act('click', T.middle(closer), closedTest, 5, title .. ' closes with its close button')
	end)
end

-- the Quest Log
local function questUi()
	local c = modules.game_questlog and modules.game_questlog.questLogController
	return c and c.ui
end
openStep('questLogButton', 'the Quest Log', function() return questUi() and questUi():isVisible() end)
T.addShot('g5-questlog')
closeStep('the Quest Log', function() return questUi():recursiveGetChildById('closeButton') end, function() return not (questUi() and questUi():isVisible()) end)

-- the Cyclopedia: every tab clicked (a tab grows from 34 to 150 px when chosen), a search typed in the Bestiary
local function cycloUi()
	local c = modules.game_cyclopedia and modules.game_cyclopedia.controllerCyclopedia
	return c and c.ui
end
openStep('CyclopediaButton', 'the Cyclopedia', function() return cycloUi() and cycloUi():isVisible() end)
for _, tab in ipairs({ 'items', 'bestiary', 'charms', 'map', 'houses', 'character', 'bosstiary', 'bossSlot', 'magicalArchives' }) do
	T.add(function()
		local button = cycloUi() and cycloUi():recursiveGetChildById(tab)
		if not T.check(button ~= nil and button:isVisible(), 'the Cyclopedia has its "' .. tab .. '" tab') then
			T.nextStep()
			return
		end
		T.act('click', T.middle(button), function() return button:getWidth() > 100 end, 5, 'the Cyclopedia\'s "' .. tab .. '" tab opens')
	end)
	T.addShot('g6-cyclopedia-' .. tab)
	if tab == 'bestiary' then
		T.add(function()
			local field = textEditIn(cycloUi())
			if not T.check(field ~= nil, 'the Bestiary has a search field') then
				T.nextStep()
				return
			end
			T.act('click', T.middle(field), function() return T.keysReach(field) end, 3, 'a click into the Bestiary\'s search: the keys go there')
		end)
		T.add(function()
			local field = textEditIn(cycloUi())
			T.act('type', T.hex('rat'), function() return field and field:getText() == 'rat' end, 5, '"rat" typed into the Bestiary\'s search')
		end)
		T.addShot('g6-cyclopedia-bestiary-search')
	end
	if tab == 'character' then
		T.add(function()
			local titles = byText(cycloUi(), 'Character Titles')
			if not T.check(titles ~= nil, 'the Character tab lists "Character Titles"') then
				T.nextStep()
				return
			end
			T.act('click', T.middle(titles), function() return true end, 1, 'a click on "Character Titles"')
		end)
		T.addShot('g6-cyclopedia-titles')
	end
end
closeStep('the Cyclopedia', function() return cycloUi():recursiveGetChildById('CloseButton') end, function() return not (cycloUi() and cycloUi():isVisible()) end)

-- the Store: its categories come from the server; a search typed
local function storeUi()
	local c = modules.game_store and modules.game_store.controllerShop
	return c and c.ui
end
openStep('Store shop', 'the Store', function() return storeUi() and storeUi():isVisible() end)
T.add(function()
	scheduleEvent(T.nextStep, 2000)
end)
T.addShot('g7-store')
T.add(function()
	local field = textEditIn(storeUi())
	if not field then
		T.finding('the Store shows no search field in this view')
		T.nextStep()
		return
	end
	T.act('click', T.middle(field), function() return T.keysReach(field) end, 3, 'a click into the Store\'s search: the keys go there')
end)
T.add(function()
	local field = textEditIn(storeUi())
	if not field or not T.keysReach(field) then
		T.nextStep()
		return
	end
	T.act('type', T.hex('potion'), function() return field:getText() == 'potion' end, 5, '"potion" typed into the Store\'s search')
end)
T.addShot('g7-store-search')
closeStep('the Store', function() return storeUi():recursiveGetChildById('btnClose') end, function() return not (storeUi() and storeUi():isVisible()) end)

-- the Wheel of Destiny below level 51: the game offers its preview
T.add(function()
	local button = mainButton('lunarisWheelButton')
	if not T.check(button ~= nil and button:isVisible(), 'the Wheel of Destiny: its button is on the main panel') then
		T.nextStep()
		return
	end
	-- (the wheel's own box below level 51: its words, Close and Preview)
	T.act('click', T.middle(button), function() return byText(rootWidget, 'Preview') ~= nil or rootWidget:recursiveGetChildById('wheelWindow') ~= nil end, 8,
		'a click on the wheel\'s button answers (level 20: the preview offer)')
end)
T.addShot('g8-wheel-offer')
T.add(function()
	local preview = byText(rootWidget, 'Preview')
	if not preview then
		T.nextStep()
		return
	end
	T.act('click', T.middle(preview), function()
		local w = rootWidget:recursiveGetChildById('wheelWindow')
		return w ~= nil and w:isVisible()
	end, 8, '"Preview" opens the wheel')
end)
T.addShot('g8-wheel')
closeStep('the wheel', function()
	local w = rootWidget:recursiveGetChildById('wheelWindow')
	return w and w:recursiveGetChildById('closeButton')
end, function()
	local w = rootWidget:recursiveGetChildById('wheelWindow')
	return not (w and w:isVisible())
end)

-- the Exaltation Forge from its button (away from a forge: its own notice)
local function forgeUi()
	local c = modules.game_forge and modules.game_forge.ForgeController
	return c and c.ui
end
openStep('ForgeButton', 'the Exaltation Forge', function() return forgeUi() and forgeUi():isVisible() end)
T.addShot('g9-forge')
closeStep('the Exaltation Forge', function() return byText(forgeUi(), 'Close') end, function() return not (forgeUi() and forgeUi():isVisible()) end)

-- 15. the Helper with its keys (Ctrl+J), a monster typed into its ignore list and taken out again
local function helperWindow()
	local w = rootWidget:recursiveGetChildById('lunarisHelpersWindow')
	return w and w:isVisible() and w or nil
end
T.add(function()
	T.act('key', 'ctrl+j', function() return helperWindow() ~= nil end, 5, 'Ctrl+J opens the Helper')
end)
T.addShot('g10-helper')
T.add(function()
	local tabBar = helperWindow():recursiveGetChildById('tabBar')
	local tab = tabBar and tabBar.getTab and tabBar:getTab('Targeting')
	if not T.check(tab ~= nil, 'the Helper has its Targeting tab') then
		T.nextStep()
		return
	end
	T.act('click', T.middle(tab), function() return helperWindow():recursiveGetChildById('ignoreName') ~= nil end, 3, 'a click opens Targeting')
end)
T.add(function()
	local field = helperWindow():recursiveGetChildById('ignoreName')
	T.act('click', T.middle(field), function() return T.keysReach(field) end, 3, 'a click into "Monster name": the keys go there')
end)
T.add(function()
	local field = helperWindow():recursiveGetChildById('ignoreName')
	T.act('type', T.hex('Rat'), function() return field:getText() == 'Rat' end, 3, '"Rat" typed')
end)
T.add(function()
	T.act('key', 'enter', function()
		return findIn(helperWindow():recursiveGetChildById('ignoreList'), function(w) return (w.getText and w:getText() or ''):find('Rat', 1, true) == 1 end) ~= nil
	end, 3, 'Enter adds it to the ignore list')
end)
T.addShot('g10-helper-ignore')
T.add(function()
	local entry = findIn(helperWindow():recursiveGetChildById('ignoreList'), function(w) return (w.getText and w:getText() or ''):find('Rat', 1, true) == 1 end)
	T.act('click', T.middle(entry), function()
		return findIn(helperWindow():recursiveGetChildById('ignoreList'), function(w) return (w.getText and w:getText() or ''):find('Rat', 1, true) == 1 end) == nil
	end, 3, 'a click on it takes it out again')
end)
-- a preset name the settings file can't keep (the wheel review's finding (5)): refused with a word, nothing saved
local failures = {}
T.add(function()
	local tm = modules.game_textmessage
	if tm and tm.displayFailureMessage and not tm.deepWrapped then
		local real = tm.displayFailureMessage
		tm.displayFailureMessage = function(text, ...)
			failures[#failures + 1] = tostring(text)
			return real(text, ...)
		end
		tm.deepWrapped = true
	end
	local tab = helperWindow():recursiveGetChildById('tabBar'):getTab('Setups')
	T.act('click', T.middle(tab), function() return helperWindow():recursiveGetChildById('presetName') ~= nil end, 3, 'a click opens Setups')
end)
T.add(function()
	local field = helperWindow():recursiveGetChildById('presetName')
	T.act('click', T.middle(field), function() return T.keysReach(field) end, 3, 'a click into "Preset name": the keys go there')
end)
T.add(function()
	local field = helperWindow():recursiveGetChildById('presetName')
	T.act('type', T.hex('Hunt:Rats'), function() return field:getText() == 'Hunt:Rats' end, 3, '"Hunt:Rats" typed')
end)
T.add(function()
	local before = #failures
	T.act('click', T.middle(helperWindow():recursiveGetChildById('presetSave')), function() return #failures > before end, 3,
		'Save refuses a name with ":" (' .. tostring(failures[#failures]) .. ')')
end)
T.add(function()
	local names = modules.game_lunaris_helpers.presetNames and modules.game_lunaris_helpers.presetNames() or {}
	local saved = false
	for _, n in ipairs(names) do
		if n:find('Hunt', 1, true) then
			saved = true
		end
	end
	T.check(not saved, 'no preset was saved (' .. tostring(failures[#failures]) .. ')')
	T.nextStep()
end)
-- Settings > "Change Key": Escape keeps the old key, a free key becomes the new one, and the Helper stays open either
-- way (the capture ended on the key's DOWN and let go of the keyboard, so the key's PRESS went on to the Helper's
-- window: Escape closed it; the client chat's sweep, 2026-10-06)
local function helperAny() -- (shown or not)
	return rootWidget:recursiveGetChildById('lunarisHelpersWindow')
end
local function keyLabel(id)
	local w = helperAny()
	local label = w and w:recursiveGetChildById(id)
	return label and label:getText() or nil
end
T.add(function()
	local tab = helperWindow():recursiveGetChildById('tabBar'):getTab('Settings')
	T.act('click', T.middle(tab), function()
		local row = helperWindow() and helperWindow():recursiveGetChildById('windowRow')
		return row ~= nil and row:isVisible()
	end, 3, 'a click opens Settings')
end)
local windowKeyBefore
T.add(function()
	local row = helperWindow():recursiveGetChildById('windowRow')
	windowKeyBefore = keyLabel('windowKey')
	T.act('click', T.middle(row:getChildById('changeKey')), function() return keyLabel('windowKey') == 'Press a Key' end, 3,
		'"Change Key" beside the window key waits for a key')
end)
T.add(function()
	T.act('key', 'escape', function() return keyLabel('windowKey') ~= 'Press a Key' end, 3, 'Escape ends the wait')
end)
T.add(function()
	scheduleEvent(function()
		T.check(keyLabel('windowKey') == windowKeyBefore, 'the window key is kept ("' .. tostring(keyLabel('windowKey')) .. '", was "' .. tostring(windowKeyBefore) .. '")')
		T.check(helperWindow() ~= nil, 'the Helper is still open after that Escape')
		if not helperWindow() then
			-- (the old code closed it: open it again for the steps after)
			modules.game_lunaris_helpers.show('Settings')
		end
		T.nextStep()
	end, 500)
end)
T.add(function()
	local tab = helperWindow():recursiveGetChildById('tabBar'):getTab('Settings')
	local row = helperWindow():recursiveGetChildById('attackRow')
	if not row:isVisible() then
		T.act('click', T.middle(tab), function() return row:isVisible() end, 3, 'Settings is open again')
		return
	end
	T.nextStep()
end)
-- (the attack key is put back after the check, and on every way out: the key is saved in the build's settings, and a
-- suite run on the same build later, the Helper suite's Alt+A, found F9 there; client chat 2, 2026-10-07)
local attackKeyBefore
local function attackKeyNow()
	local f = modules.game_lunaris_helpers and modules.game_lunaris_helpers.attackKeyText
	return f and f() or nil
end
local function putAttackKeyBack()
	if attackKeyBefore and attackKeyBefore ~= '' then
		for _, mode in ipairs({ CHAT_MODE.ON, CHAT_MODE.OFF }) do
			Keybind.setPrimaryActionKey('Helper', 'Turn Attacking On or Off', Keybind.currentPreset, attackKeyBefore, mode)
		end
	end
end
T.onFinish(putAttackKeyBack)
T.add(function()
	local row = helperWindow():recursiveGetChildById('attackRow')
	attackKeyBefore = attackKeyNow()
	T.act('click', T.middle(row:getChildById('changeKey')), function() return keyLabel('attackKey') == 'Press a Key' end, 3,
		'"Change Key" beside the attack key waits for a key')
end)
T.add(function()
	T.act('key', 'f9', function() return keyLabel('attackKey') ~= 'Press a Key' end, 3, 'F9 pressed: the wait ends')
end)
T.add(function()
	scheduleEvent(function()
		T.check(keyLabel('attackKey') == 'F9', 'F9 is the attack key now ("' .. tostring(keyLabel('attackKey')) .. '")')
		T.check(helperWindow() ~= nil, 'the Helper is still open after F9')
		if not helperWindow() then
			modules.game_lunaris_helpers.show('Settings')
		end
		T.nextStep()
	end, 500)
end)
T.addShot('g10-helper-keys')
T.add(function()
	putAttackKeyBack()
	T.check(attackKeyBefore ~= nil and attackKeyBefore ~= '' and attackKeyNow() == attackKeyBefore,
		'the attack key is put back after the check ("' .. tostring(attackKeyNow()) .. '", was "' .. tostring(attackKeyBefore) .. '")')
	T.nextStep()
end)
T.add(function()
	T.act('key', 'ctrl+j', function() return helperWindow() == nil end, 5, 'Ctrl+J closes the Helper')
end)

-- 16. the action bar: a spell put on a free slot by its right-click menu, a hotkey given to it, the hotkey pressed
local SLOT = '1.6'
local function slotWidget()
	local bars = modules.game_actionbar and modules.game_actionbar.actionBars
	local bar = bars and bars[1]
	return bar and bar.tabBar and bar.tabBar:getChildById(SLOT)
end
local function actionUi()
	local c = modules.game_actionbar and modules.game_actionbar.ActionBarController
	return c and c.ui
end
T.add(function()
	local slot = slotWidget()
	if not T.check(slot ~= nil and slot:isVisible(), 'action bar 1 shows its slot ' .. SLOT) then
		T.nextStep()
		return
	end
	T.act('rclick', T.middle(slot), function() return T.menuItem('Assign Spell') ~= nil end, 3, 'a right-click on slot ' .. SLOT .. ' shows "Assign Spell"')
end)
T.add(function()
	local item = T.menuItem('Assign Spell')
	if not item then
		T.request('key', 'escape', function() T.nextStep() end)
		return
	end
	T.act('click', T.middle(item), function()
		local ui = actionUi()
		return ui and ui:isVisible() and ui:recursiveGetChildById('searchText') ~= nil
	end, 5, '"Assign Spell" opens the spell list')
end)
T.add(function()
	if not (actionUi() and actionUi():isVisible()) then
		T.nextStep()
		return
	end
	local field = actionUi():recursiveGetChildById('searchText')
	T.act('click', T.middle(field), function() return T.keysReach(field) end, 3, 'a click into its search: the keys go there')
end)
T.add(function()
	if not (actionUi() and actionUi():isVisible()) then
		T.nextStep()
		return
	end
	local field = actionUi():recursiveGetChildById('searchText')
	T.act('type', T.hex('light'), function() return field:getText() == 'light' end, 3, '"light" typed into the search')
end)
T.addShot('g11-assign-spell')
T.add(function()
	if not (actionUi() and actionUi():isVisible()) then
		T.check(false, 'the spell list is open (no slot steps without it)')
		T.nextStep()
		return
	end
	local list = actionUi():recursiveGetChildById('spellList')
	local row = findIn(list, function(w) return (w.getText and w:getText() or ''):find('utevo lux', 1, true) ~= nil end)
	if not T.check(row ~= nil, 'the list shows Light (utevo lux)') then
		T.nextStep()
		return
	end
	T.act('click', T.middle(row), function() return row:isChecked() end, 3, 'a click chooses Light')
end)
T.add(function()
	if not (actionUi() and actionUi():isVisible()) then
		T.nextStep()
		return
	end
	local ok = actionUi():recursiveGetChildById('buttonOk')
	T.act('click', T.middle(ok), function()
		local slot = slotWidget()
		return slot and slot.cache and slot.cache.isSpell and slot.cache.param == 'utevo lux' and not (actionUi() and actionUi():isVisible())
	end, 5, 'Ok puts Light on slot ' .. SLOT)
end)
T.add(function()
	T.act('rclick', T.middle(slotWidget()), function() return T.menuItem('Assign Hotkey') ~= nil or T.menuItem('Edit Hotkey') ~= nil end, 3,
		'its right-click menu offers a hotkey')
end)
T.add(function()
	local item = T.menuItem('Assign Hotkey') or T.menuItem('Edit Hotkey')
	if not item then
		T.request('key', 'escape', function() T.nextStep() end)
		return
	end
	T.act('click', T.middle(item), function() return rootWidget:recursiveGetChildById('assignTextWindow') ~= nil end, 5, 'it opens the hotkey window')
end)
T.add(function()
	T.act('key', 'f6', function()
		local w = rootWidget:recursiveGetChildById('assignTextWindow')
		local display = w and w:recursiveGetChildById('display')
		return display and (display:getText() or ''):find('F6', 1, true) ~= nil
	end, 3, 'F6 pressed: the window shows it')
end)
T.addShot('g11-hotkey')
T.add(function()
	local w = rootWidget:recursiveGetChildById('assignTextWindow')
	local ok = w and w:recursiveGetChildById('buttonOk')
	T.act('click', T.middle(ok), function()
		local slot = slotWidget()
		return slot and slot.cache and tostring(slot.cache.hotkey or ''):find('F6', 1, true) ~= nil and rootWidget:recursiveGetChildById('assignTextWindow') == nil
	end, 5, 'Ok gives slot ' .. SLOT .. ' the hotkey F6')
end)
local cooldowns = {}
T.add(function()
	-- (the chat line keeps the keys; with chat on an F-key still reaches the action bar). The server's answer to a cast
	-- it took is the spell's cooldown: support group (3) for Light
	if not T.cooldownWatch then
		T.cooldownWatch = function(groupId) cooldowns[#cooldowns + 1] = groupId end
		connect(g_game, { onSpellGroupCooldown = T.cooldownWatch })
	end
	local before = #cooldowns
	T.act('key', 'f6', function()
		for i = before + 1, #cooldowns do
			if cooldowns[i] == 3 then
				return true
			end
		end
		return false
	end, 5, 'F6 casts Light (the server answers with its cooldown)')
end)
T.add(function()
	T.keep['actionbar'] = SLOT .. '=utevo lux'
	T.nextStep()
end)

-- 17. Options from its button: every page clicked, two options changed by a click and their effect seen
local function optionsWindow()
	return T.window('optionsWindow')
end
openStep('optionsMainButton', 'Options', function() return optionsWindow() ~= nil end)
T.add(function()
	-- the pages: each category's button, then each of its sub-pages
	local bar = optionsWindow():recursiveGetChildById('optionsTabBar')
	local categories = {}
	for _, c in ipairs(bar and bar:getChildren() or {}) do
		if c:getChildById('Button') then
			categories[#categories + 1] = c
		end
	end
	T.check(#categories >= 5, 'Options lists its pages (' .. #categories .. ')')
	local i = 0
	local function nextCategory()
		i = i + 1
		local category = categories[i]
		if not category then
			T.nextStep()
			return
		end
		local button = category:getChildById('Button')
		local title = button:recursiveGetChildById('Title')
		local name = title and title:getText() or tostring(i)
		T.request('click', T.middle(button), function()
			T.request('shot', 'g12-options-' .. i .. '-' .. name:gsub('[^%w]', ''), function()
				-- its sub-pages (shown only now)
				local subs = {}
				for _, s in ipairs(category:getChildren()) do
					if s ~= button and s:isVisible() and s.getText then
						subs[#subs + 1] = s
					end
				end
				local j = 0
				local function nextSub()
					j = j + 1
					local sub = subs[j]
					if not sub then
						nextCategory()
						return
					end
					T.request('click', T.middle(sub), function()
						T.request('shot', 'g12-options-' .. i .. '-' .. j, nextSub)
					end)
				end
				nextSub()
			end)
		end)
	end
	nextCategory()
end)
-- Interface > Console: "Show timestamps" off by a click, and the next chat line has none (kept for the next start)
local function optionCheck(id)
	return findIn(optionsWindow(), function(w) return w:getId() == id end)
end
local function openOptionPage(categoryTitle, subText)
	T.add(function()
		local bar = optionsWindow():recursiveGetChildById('optionsTabBar')
		local category = findIn(bar, function(w) return w:getClassName() ~= 'UILabel' and w:getChildById('Button') and w:getChildById('Button'):recursiveGetChildById('Title') and w:getChildById('Button'):recursiveGetChildById('Title'):getText() == categoryTitle end)
		if not T.check(category ~= nil, 'Options has the page "' .. categoryTitle .. '"') then
			T.nextStep()
			return
		end
		T.request('click', T.middle(category:getChildById('Button')), function()
			-- (the page list opens this section and closes the open one after the click: the sub's place is read once
			-- it has settled; read at once it could be the old one, and the click went into empty space; client chat 2,
			-- 2026-10-07)
			scheduleEvent(function()
				local sub = subText and byText(category, subText)
				if subText and not T.check(sub ~= nil, '"' .. categoryTitle .. '" has "' .. subText .. '"') then
					T.nextStep()
					return
				end
				if sub then
					T.request('click', T.middle(sub), function() scheduleEvent(T.nextStep, 300) end)
				else
					scheduleEvent(T.nextStep, 300)
				end
			end, 400)
		end)
	end)
end
openOptionPage('Interface', 'Console')
T.add(function()
	local box = optionCheck('showTimestampsInConsole')
	if not T.check(box ~= nil and box:isVisible(), 'Interface > Console shows "Show timestamps"') then
		T.nextStep()
		return
	end
	local before = box:isChecked()
	T.act('click', T.middle(box), function() return modules.client_options.getOption('showTimestampsInConsole') == not before end, 3,
		'a click turns "Show timestamps" ' .. (before and 'off' or 'on'))
end)
T.addShot('g13-options-console')
openOptionPage('Interface', 'HUD')
T.add(function()
	local box = optionCheck('displayNames')
	if not T.check(box ~= nil and box:isVisible(), 'Interface > HUD shows "Show Creature Names"') then
		T.nextStep()
		return
	end
	T.act('click', T.middle(box), function() return not modules.game_interface.getMapPanel():isDrawingNames() end, 3,
		'a click on "Show Creature Names": the map stops drawing names')
end)
T.addShot('g13-options-no-names')
T.add(function()
	T.act('click', T.middle(optionCheck('displayNames')), function() return modules.game_interface.getMapPanel():isDrawingNames() end, 3,
		'a second click: the names are back')
end)
-- Misc. > Help: "Report a Problem..." (the problem report, typed and sent)
openOptionPage('Misc.', 'Help')
T.add(function()
	local button = optionCheck('reportProblemButton')
	if not T.check(button ~= nil and button:isVisible(), 'Misc. > Help shows "Report a Problem..."') then
		T.nextStep()
		return
	end
	T.act('click', T.middle(button), function()
		local w = rootWidget:recursiveGetChildById('lunarisProblemWindow')
		return w ~= nil and w:isVisible()
	end, 5, '"Report a Problem..." opens its window')
end)
T.add(function()
	local w = rootWidget:recursiveGetChildById('lunarisProblemWindow')
	local field = w and w:recursiveGetChildById('description')
	T.check(field ~= nil and T.keysReach(field), 'the keys go to its description at once (' .. T.chain() .. ')')
	T.act('type', T.hex('Deep check ' .. T.RUNWORD .. ': a test report, please ignore.'), function()
		return field and field:getText():find(T.RUNWORD, 1, true) ~= nil
	end, 8, 'the description typed')
end)
T.addShot('g14-report')
T.add(function()
	local w = rootWidget:recursiveGetChildById('lunarisProblemWindow')
	T.act('click', T.middle(w:recursiveGetChildById('sendButton')), function()
		local box = T.messageBox()
		return box ~= nil and T.boxText(box) ~= '' and not w:isVisible()
	end, 15, '"Send Report": the window closes and a message comes')
end)
T.add(function()
	local box = T.messageBox()
	T.log('NOTE the report\'s answer: "' .. T.boxText(box) .. '"')
	local ok = box and byText(box, 'Ok')
	T.act('click', T.middle(ok), function() return T.messageBox() == nil end, 3, 'its Ok closes the message')
end)
T.add(function()
	local w = optionsWindow()
	local ok = w and w:recursiveGetChildById('okButton')
	if not ok then
		T.nextStep()
		return
	end
	T.act('click', T.middle(ok), function() return optionsWindow() == nil end, 5, 'Ok closes Options')
end)
T.add(function()
	T.keep['option:showTimestampsInConsole'] = tostring(modules.client_options.getOption('showTimestampsInConsole'))
	T.check(keysInConsole(), 'after Options the keys are back in the chat line (' .. T.chain() .. ')')
	T.nextStep()
end)
local afterWords = 'deep after options ' .. T.RUNWORD
say(afterWords, function()
	for _, line in ipairs(tabLines('Local Chat')) do
		if line:find(afterWords, 1, true) then
			return line:match('^%d%d:%d%d ') == nil
		end
	end
	return false
end, 5, 'typing in Local Chat works after Options, and the line has no time (the option took effect)')

-- 18. the Bug Report with its keys (Ctrl+Z): typed, then Cancel
T.add(function()
	T.act('key', 'ctrl+z', function()
		return findIn(rootWidget, function(w) return w:getId() == 'bugTextEdit' end) ~= nil
	end, 5, 'Ctrl+Z opens the bug report')
end)
T.add(function()
	local field = findIn(rootWidget, function(w) return w:getId() == 'bugTextEdit' end)
	if not T.keysReach(field) then
		T.request('click', T.middle(field), function() T.nextStep() end)
		return
	end
	T.nextStep()
end)
T.add(function()
	local field = findIn(rootWidget, function(w) return w:getId() == 'bugTextEdit' end)
	T.act('type', T.hex('deep check'), function() return field:getText() == 'deep check' end, 3, 'the bug report takes typing')
end)
T.add(function()
	local field = findIn(rootWidget, function(w) return w:getId() == 'bugTextEdit' end)
	local cancel = field and byText(field:getParent():getParent(), 'Cancel') or byText(rootWidget, 'Cancel')
	T.act('click', T.middle(cancel), function() return findIn(rootWidget, function(w) return w:getId() == 'bugTextEdit' end) == nil end, 3,
		'Cancel closes it (nothing sent)')
end)

-- 19. logging out from the main panel's button: "Are you sure?", Yes
T.add(function()
	local specials = mainPanel() and mainPanel():recursiveGetChildById('specials')
	local button = specials and specials:recursiveGetChildById('logoutButton')
	if not T.check(button ~= nil and button:isVisible(), 'the main panel has its logout button') then
		T.nextStep()
		return
	end
	T.act('click', T.middle(button), function() return T.messageBox() ~= nil end, 5, 'the logout button asks first')
end)
T.add(function()
	local box = T.messageBox()
	local yes = box and byText(box, 'Yes')
	if not yes then
		T.nextStep()
		return
	end
	T.act('click', T.middle(yes), function() return not g_game.isOnline() and S().showing('chars') end, 15, '"Yes": logged out, the character list')
end)


-- 20. out of the game (above), the runner puts the character in a Thais depot booth; Enter takes it in again there
local function findItemWidget(id)
	local found
	local function walk(widget)
		if found or not widget:isVisible() then
			return
		end
		if widget.getItem and widget:getItem() and widget:getItem():getId() == id then
			found = widget
			return
		end
		for _, child in ipairs(widget:getChildren()) do
			walk(child)
		end
	end
	walk(rootWidget)
	return found
end
T.findItemWidget = findItemWidget
T.add(function()
	T.check(T.keysReach(chars('listCard')), 'the keys go to the character list (' .. T.chain() .. ')')
	T.request('depot', '', function(ok, result)
		T.check(ok and result == 'yes', 'the runner put the character in a Thais depot booth (it was out of the game)')
		T.nextStep()
	end, 320)
end)
T.add(function()
	T.act('key', 'enter', function() return g_game.isOnline() and g_game.getLocalPlayer() ~= nil end, 30, 'Enter: in the game again')
end)
T.add(function()
	scheduleEvent(function()
		local pos = g_game.getLocalPlayer():getPosition()
		T.check(pos.x == 32352 and pos.y == 32226 and pos.z == 7, string.format('in the depot booth (%d,%d,%d)', pos.x, pos.y, pos.z))
		T.nextStep()
	end, 2500)
end)

-- 21. the Market: the locker right-clicked, Open; the Market in it used; a search typed; an item chosen
local LOCKER = { x = 32352, y = 32225, z = 7 }
T.add(function()
	local point = mapPoint(LOCKER)
	if not T.check(point ~= nil, 'the depot locker is in sight') then
		T.nextStep()
		return
	end
	T.act('rclick', point, function() return T.menuItem('Open') ~= nil end, 3, 'a right-click on the locker shows "Open"')
end)
T.add(function()
	local item = T.menuItem('Open')
	if not item then
		T.request('key', 'escape', function() T.nextStep() end)
		return
	end
	T.act('click', T.middle(item), function() return findItemWidget(12903) ~= nil end, 5, '"Open": the locker shows its Market')
end)
T.addShot('g20-locker')
T.add(function()
	local market = findItemWidget(12903)
	if not market then
		T.nextStep()
		return
	end
	T.act('rclick', T.middle(market), function() return T.menuItem('Use') ~= nil end, 3, 'a right-click on the Market shows "Use"')
end)
T.add(function()
	local item = T.menuItem('Use')
	if not item then
		T.request('key', 'escape', function() T.nextStep() end)
		return
	end
	T.act('click', T.middle(item), function()
		local w = modules.game_market and modules.game_market.marketWindow
		return w ~= nil and w:isVisible()
	end, 8, '"Use": the Market opens')
end)
T.addShot('g21-market')
T.add(function()
	local w = modules.game_market.marketWindow
	local field = w and w:recursiveGetChildById('searchText')
	if not T.check(field ~= nil and field:isVisible(), 'the Market has its search field') then
		T.nextStep()
		return
	end
	T.act('click', T.middle(field), function() return T.keysReach(field) end, 3, 'a click into the Market\'s search: the keys go there')
end)
T.add(function()
	local w = modules.game_market.marketWindow
	local field = w:recursiveGetChildById('searchText')
	T.act('type', T.hex('sword'), function() return field:getText() == 'sword' end, 5, '"sword" typed into the search')
end)
T.add(function()
	local w = modules.game_market.marketWindow
	local list = w:recursiveGetChildById('itemList')
	T.waitFor(function() return list and #list:getChildren() > 0 end, 5, function(ok)
		local names, odd = {}, 0
		for i, row in ipairs(list and list:getChildren() or {}) do
			local name = row:recursiveGetChildById('name')
			local text = name and name:getText() or ''
			if i <= 5 then
				names[#names + 1] = text
			end
			-- (a long name is cut to its column with "...": its start must still fit the search)
			if not text:lower():find('sword', 1, true) and not text:find('%.%.%.$') then
				odd = odd + 1
			end
		end
		T.check(ok and odd == 0, string.format('the list shows only swords (%d; first: %s)', list and #list:getChildren() or 0, table.concat(names, ', ')))
		T.nextStep()
	end)
end)
T.addShot('g22-market-search')
T.add(function()
	local w = modules.game_market.marketWindow
	local first = w:recursiveGetChildById('itemList'):getChildren()[1]
	if not first then
		T.nextStep()
		return
	end
	T.act('click', T.middle(first), function()
		local selected = w:recursiveGetChildById('selectedItem')
		return selected and selected.getItem and selected:getItem() ~= nil
	end, 5, 'a click on the first sword chooses it (its offers are asked for)')
end)
T.addShot('g23-market-item')
T.add(function()
	T.act('key', 'escape', function()
		local w = modules.game_market.marketWindow
		return not (w and w:isVisible())
	end, 5, 'Escape closes the Market')
end)
T.add(function()
	if not modules.game_market.marketWindow:isVisible() then
		T.nextStep()
		return
	end
	-- (a player clicks its close button when Escape does nothing)
	local close = modules.game_market.marketWindow:recursiveGetChildById('closeButton')
	T.act('click', T.middle(close), function() return not modules.game_market.marketWindow:isVisible() end, 5, 'its close button closes the Market')
end)

-- 22. out again (Ctrl+L), what must be kept written down, and the client closed with its window's close button
T.add(function()
	T.act('key', 'ctrl+l', function() return not g_game.isOnline() and S().showing('chars') end, 15, 'Ctrl+L logs out again')
end)
T.add(function()
	T.saveState()
	T.log(string.format('DONE %d passed, %d failed (phase game)', T.passed, T.failed))
	T.request('restart', 'restart', function() end, 120)
end)
