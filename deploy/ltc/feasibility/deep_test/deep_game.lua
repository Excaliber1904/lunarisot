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
say('hi', function() return console().getTab('NPCs') ~= nil and #tabLines('NPCs') >= 1 end, 8,
	'"hi" to Quentin: the NPCs tab opens with his greeting')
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
local npcLines
T.add(function()
	npcLines = #tabLines('NPCs')
	T.nextStep()
end)
say('name', function() return #tabLines('NPCs') >= npcLines + 2 end, 8, '"name" in the NPCs tab: Quentin answers there')
T.add(function()
	npcLines = #tabLines('NPCs')
	T.nextStep()
end)
say('bye', function() return #tabLines('NPCs') >= npcLines + 2 end, 8, '"bye": Quentin says goodbye')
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
	for _, child in ipairs(rootWidget:recursiveGetChildById('channelList'):getChildren()) do
		if child:getText() == 'Party' then
			entry = child
		end
	end
	T.act('click', T.middle(entry), function() return entry:isFocused() end, 3, 'a click chooses Party')
end)
T.add(function()
	local open = rootWidget:recursiveGetChildById('buttonOpen')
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

-- (filled in: the game's windows, hotkeys and the action bar; see below the Market)

-- 20. logging out with the keys (Ctrl+L): the character list; the runner puts the character in a Thais depot booth while
-- it is out; Enter takes it in again there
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
	T.act('key', 'ctrl+l', function() return not g_game.isOnline() and S().showing('chars') end, 15, 'Ctrl+L logs out: the character list')
end)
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
			if not text:lower():find('sword', 1, true) then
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
