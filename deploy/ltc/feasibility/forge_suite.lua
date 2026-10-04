-- Lunaris Client Exaltation Forge suite, client side (test only, never shipped). Run by
-- deploy/ltc/feasibility/forge-run.ps1 together with the server helper deploy/tests/p4_forge_suite.lua (same seconds,
-- counted from entering the world). It logs in as "Forge Tester" (credentials from a temporary creds.txt) and checks the
-- forge window against what the server sent and did. Lines "[FORGE] PASS/FAIL name: detail", then "[FORGE] DONE".
-- Round 1 (the crash the owner hit, C1): every item picture in every tab of the forge window is clicked in every control
-- mode (Left Smart-Click, Classic Controls with loot on the right or the left button, Regular Controls). OTClient 4.1
-- calls g_game.move with no position for an item drawn in a window, and its C++ then corrupts the heap on Windows: a
-- build without the fix closes at the first such click. "[FORGE] REALCLICK x y" asks the runner for a real mouse click
-- (posted to the window), so the same click also goes through the client's own input path.
LunarisForgeSuite = {}

local cfg, results = {}, {}
local loginAt, started = nil, false
local texts = {} -- the server's texts: { at, text }
local originalWarning

local function log(text)
	(originalWarning or g_logger.warning)('[FORGE] ' .. text)
end

-- (game_forge is a sandboxed module: its globals live in modules.game_forge)
local function F()
	return modules.game_forge and modules.game_forge.ForgeController
end

local function now()
	return g_clock.millis()
end

local function result(name, ok, detail)
	results[#results + 1] = { name = name, ok = ok and true or false }
	log(string.format('%s %s: %s', ok and 'PASS' or 'FAIL', name, tostring(detail)))
end

local plan = {}
local function at(seconds, fn)
	plan[#plan + 1] = { at = seconds, fn = fn }
end
local function check(seconds, name, fn)
	plan[#plan + 1] = {
		at = seconds,
		fn = function()
			local ok, passed, detail = pcall(fn)
			if not ok then
				result(name, false, 'error ' .. tostring(passed))
			else
				result(name, passed, detail)
			end
		end,
	}
end

-- ------------------------------------------------------------------------------------------------- helpers
local function forgeWindow()
	local c = F()
	if not c or not c.ui or c.ui:isDestroyed() or not c.ui:isVisible() then
		return nil
	end
	return c.ui
end

-- every shown item picture under a widget, in drawing order
local function itemPictures(root)
	local list = {}
	local function walk(w)
		for _, child in ipairs(w:getChildren()) do
			if child:isVisible() then
				if child:getClassName() == 'UIItem' then
					list[#list + 1] = child
				end
				walk(child)
			end
		end
	end
	if root then
		walk(root)
	end
	return list
end

local function centre(widget)
	local r = widget:getRect()
	return { x = r.x + math.floor(r.width / 2), y = r.y + math.floor(r.height / 2) }
end

-- a click as the game screen gets it: press, then release over the same point (UIItem acts on release)
local function clickItem(widget, button)
	if not widget or widget:isDestroyed() or not widget:isVisible() then
		return false
	end
	local pos = centre(widget)
	if widget.onMousePress then
		pcall(widget.onMousePress, widget, pos, button)
	end
	local ok, err = pcall(widget.onMouseRelease, widget, pos, button)
	if not ok then
		log('click error (Lua, caught): ' .. tostring(err))
	end
	return true
end

-- close whatever a click opened on top of the forge (a context menu, a use-with cursor)
local function tidyUp()
	for _, child in ipairs(rootWidget:getChildren()) do
		if child:isVisible() and child:getClassName() == 'UIPopupMenu' then
			child:destroy()
		end
	end
	if modules.game_interface and modules.game_interface.cancelUseWith then
		pcall(modules.game_interface.cancelUseWith)
	end
end

local modes = {
	{ id = 'smart', mouse = 2, loot = 0, buttons = { MouseLeftButton }, label = 'Left Smart-Click' },
	{ id = 'classic_right', mouse = 1, loot = 0, buttons = { MouseRightButton }, label = 'Classic Controls, loot on the right button' },
	{ id = 'classic_left', mouse = 1, loot = 2, buttons = { MouseLeftButton }, label = 'Classic Controls, loot on the left button' },
	{ id = 'regular', mouse = 0, loot = 0, buttons = { MouseLeftButton, MouseRightButton }, label = 'Regular Controls' },
}

local function setMode(mode)
	local o = modules.client_options
	o.setOption('mouseControlMode', mode.mouse, true)
	o.setOption('lootControlMode', mode.loot, true)
end

local function modeNow()
	local o = modules.client_options
	return string.format('classicControl %s, smartLeftClick %s, lootControlMode %s', tostring(o.getOption('classicControl')),
		tostring(o.getOption('smartLeftClick')), tostring(o.getOption('lootControlMode')))
end

-- the Convergence box as a player ticks it: the box itself changes and the window reacts to its change (calling
-- toggleConvergence from here would run twice: the window's binding sets the box, and the box's change calls it again)
local function setConvergence(isTransfer, on)
	local w = forgeWindow()
	local box = w and w:recursiveGetChildById(isTransfer and 'transfer_convergence' or 'fusion_convergence')
	if box and box:isChecked() ~= on then
		box:setChecked(on)
	end
	return box ~= nil
end

-- the tabs as the window's own tab pictures switch them, with a list item chosen so the big pictures show too
-- (each tab's steps run 0.4 s apart: the window draws a tab's parts a moment after it is switched)
local function selectFirstFusion(c)
	local first = c.fusion.currentList and c.fusion.currentList[1]
	if first then
		c.fusion.handleSelect(first)
	end
end
local tabs = {
	{ id = 'fusion', steps = {
		function(c)
			c:toggleFusionMenu()
			setConvergence(false, false)
		end,
		selectFirstFusion,
	} },
	{ id = 'convergence', steps = {
		function(c)
			c:toggleFusionMenu()
		end,
		function()
			setConvergence(false, true)
		end,
		selectFirstFusion,
	}, close = function()
		setConvergence(false, false)
	end },
	{ id = 'transfer', steps = {
		function(c)
			c:toggleTransferMenu()
		end,
		function(c)
			local donors = c.transfer.currentList and c.transfer.currentList.donors
			if donors and donors[1] then
				c.transfer.handleSelect(donors[1])
			end
		end,
	} },
	{ id = 'conversion', steps = {
		function(c)
			c:toggleConversionMenu()
		end,
	} },
	{ id = 'history', steps = {
		function(c)
			c:toggleHistoryMenu()
		end,
	} },
}

-- ------------------------------------------------------------------------------------------------- round 1: clicks
local clickLog = {}
local function round1()
	local R = 6
	check(R, 'r1_window_open', function()
		local w = forgeWindow()
		local c = F()
		return w ~= nil, w and string.format('the forge window is open: %d fusion items, %d transfer donors',
			#(c.fusion.items or {}), #((c.transfer.items or {}).donors or {})) or 'no forge window'
	end)
	local t = R + 1
	for _, mode in ipairs(modes) do
		at(t, function()
			setMode(mode)
			log('mode ' .. mode.id .. ': ' .. modeNow())
		end)
		t = t + 0.5
		for _, tab in ipairs(tabs) do
			for _, step in ipairs(tab.steps) do
				at(t, function()
					local c = F()
					if c and forgeWindow() then
						step(c)
					end
				end)
				t = t + 0.4
			end
			t = t + 0.3
			at(t, function()
				local entry = { mode = mode.id, tab = tab.id, pictures = 0, clicks = 0 }
				local c = F()
				entry.convergence = c and c.fusion.isConvergence
				if tab.id == 'convergence' and not entry.convergence then
					entry.notConvergence = true
				elseif tab.id == 'fusion' and entry.convergence then
					entry.stillConvergence = true
				end
				clickLog[#clickLog + 1] = entry
				local w = forgeWindow()
				if not w then
					entry.missing = true
					return
				end
				local pictures = itemPictures(w)
				entry.pictures = #pictures
				for i, item in ipairs(pictures) do
					local thing = item:getItem()
					for _, button in ipairs(mode.buttons) do
						-- (written before the click: after a crash the log shows the click that did it)
						log(string.format('click %s %s %d/%d item %s virtual %s button %d', mode.id, tab.id, i, #pictures,
							thing and tostring(thing:getId()) or 'none', tostring(item:isVirtual()), button))
						if clickItem(item, button) then
							entry.clicks = entry.clicks + 1
						end
						tidyUp()
						if not forgeWindow() then
							entry.closed = true
							return
						end
					end
				end
			end)
			t = t + 0.5
			if tab.close then
				at(t, function()
					local c = F()
					if c then
						tab.close(c)
					end
				end)
				t = t + 0.3
			end
		end
	end
	check(t, 'r1_clicks', function()
		local total, issues = 0, {}
		for _, e in ipairs(clickLog) do
			total = total + e.clicks
			if e.missing then
				issues[#issues + 1] = e.mode .. '/' .. e.tab .. ': no window'
			elseif e.closed then
				issues[#issues + 1] = e.mode .. '/' .. e.tab .. ': the window closed'
			elseif e.pictures == 0 and e.tab ~= 'history' then -- (the history is text only)
				issues[#issues + 1] = e.mode .. '/' .. e.tab .. ': no item pictures'
			elseif e.notConvergence or e.stillConvergence then
				issues[#issues + 1] = e.mode .. '/' .. e.tab .. ': the Convergence box did not follow'
			end
		end
		return #issues == 0 and total > 0, string.format('%d clicks on item pictures in %d mode/tab pairs, the client still runs%s',
			total, #clickLog, #issues > 0 and ('; ' .. table.concat(issues, ', ')) or '')
	end)
	-- one real click through the client's own input path (the runner posts it to the window): a fusion grid picture,
	-- Left Smart-Click
	at(t + 0.5, function()
		setMode(modes[1])
		local c = F()
		if c and forgeWindow() then
			c:toggleFusionMenu()
		end
	end)
	at(t + 0.9, function()
		setConvergence(false, false)
	end)
	local realTarget
	at(t + 1.3, function()
		local c = F()
		local w = forgeWindow()
		-- nothing chosen first, so the click's own effect shows: the fusion list's last picture (its first is chosen
		-- when the tab opens)
		c.fusion.selected = c.baseSelected and table.recursivecopy(c.baseSelected) or c.fusion.selected
		-- (the list's pictures are the small ones: the others are the big pictures of the chosen item)
		local pictures, sizes = {}, {}
		for _, item in ipairs(itemPictures(w)) do
			local size = item:getSize()
			sizes[#sizes + 1] = string.format('%s:%dx%d%s', item:getItem() and tostring(item:getItem():getId()) or '-', size.width,
				size.height, item:isVirtual() and 'v' or '')
			if not item:isVirtual() and item:getItem() and size.width <= 34 and size.height <= 34 then
				pictures[#pictures + 1] = item
			end
		end
		log('fusion tab pictures: ' .. table.concat(sizes, ' '))
		local target = pictures[#pictures]
		if target then
			realTarget = target:getItem():getId()
			local p = centre(target)
			log(string.format('REALCLICK %d %d', p.x, p.y))
		else
			log('no picture for the real click')
		end
	end)
	check(t + 3.5, 'r1_real_click', function()
		local c = F()
		local chosen = c and c.fusion.selected and c.fusion.selected.id
		return forgeWindow() ~= nil and realTarget ~= nil and chosen == realTarget,
			string.format('a real left click on a fusion list picture (Left Smart-Click): the client runs, item %s chosen (clicked %s)',
				tostring(chosen), tostring(realTarget))
	end)
	return t + 4
end

-- ------------------------------------------------------------------------------------------------- round 2: engine
-- The server sets each scene and says "[forge-suite] go <n>"; the request goes out 0.3 s later, as a modified client
-- could send it (g_game.forgeRequest takes any values), and the server compares the character's items, dust and gold
-- (p4_forge_suite.lua). Here: the refusal the server showed, or the forge result it sent.
local serverErrors = {} -- g_game.onServerError: { at, code, text }
local forgeResults = {} -- g_game.forgeResultData: { at, data }
local histories = {} -- g_game.onBrowseForgeHistory: { at, page, lastPage, list (copies) }

local AT_FORGE = 'You can only fuse or transfer items at an exaltation forge.'
local CONVERGENCE_FUSION = 'A convergence fusion needs two items of classification 4 for the same body slot.'
local function fuse(first, tier, second, convergence)
	return function()
		g_game.forgeRequest(0, convergence and true or false, first, tier, second, false, false)
	end
end
local function transfer(donor, tier, receiver, convergence)
	return function()
		g_game.forgeRequest(1, convergence and true or false, donor, tier, receiver, false, false)
	end
end
local round2Cases = {
	{ 'r2_no_session', fuse(34092, 0, 34092), AT_FORGE },
	{ 'r2_too_far', fuse(34092, 0, 34092), AT_FORGE },
	{ 'r2_conversion_anywhere', function() g_game.forgeRequest(2) end, false },
	{ 'r2_fusion_two_kinds', fuse(34092, 0, 34093), 'A fusion needs two items of the same kind and tier.' },
	{ 'r2_convergence_class2', fuse(821, 0, 821, true), CONVERGENCE_FUSION },
	{ 'r2_convergence_two_slots', fuse(34092, 0, 34097, true), CONVERGENCE_FUSION },
	{ 'r2_fusion_no_classification', fuse(3003, 0, 3003), 'This item cannot reach a higher tier.' },
	{ 'r2_convergence_transfer_class2', transfer(812, 2, 821, true), 'A convergence transfer needs items of classification 4.' },
	{ 'r2_transfer_class4_to_class1', transfer(28720, 2, 3557), 'A transfer needs two items of the same classification.' },
	{ 'r2_transfer_two_slots', transfer(28720, 2, 34097), 'A transfer needs two items for the same body slot.' },
	{ 'r2_fusion_past_class_max', fuse(812, 2, 812), 'This item cannot reach a higher tier.' },
	{ 'r2_fusion', fuse(34092, 0, 34092), 'result' },
	{ 'r2_convergence_fusion', fuse(34092, 0, 34093, true), 'result' },
	{ 'r2_transfer', transfer(28720, 2, 34092), 'result' },
	{ 'r2_convergence_transfer', transfer(28720, 2, 34097, true), 'result' },
	{ 'r2_transfer_class2', transfer(812, 2, 821), 'result' },
	{ 'r2_conversions_no_capacity', function()
		g_game.forgeRequest(2)
		scheduleEvent(function()
			g_game.forgeRequest(3)
		end, 400)
	end, 'There is no room for the' },
}

local function since(from)
	local list = {}
	for _, entry in ipairs(serverErrors) do
		if entry.at >= from then
			list[#list + 1] = entry.text
		end
	end
	return list
end

local function runCase(n)
	local case = round2Cases[n]
	if not case then
		-- the burst: a normal fusion every 260 ms for about 11 s, with 99 dust (the server reopens the forge meanwhile)
		local startedAt = now()
		for i = 0, 39 do
			scheduleEvent(function()
				g_game.forgeRequest(0, false, 34092, 0, 34092, false, false)
			end, i * 260)
		end
		scheduleEvent(function()
			local dust, other = 0, {}
			for _, text in ipairs(since(startedAt)) do
				if text == 'You need 100 dust for this fusion.' then
					dust = dust + 1
				elseif text ~= AT_FORGE and text ~= 'You are exhausted.' then
					other[#other + 1] = text
				end
			end
			local resultCount = 0
			for _, entry in ipairs(forgeResults) do
				if entry.at >= startedAt then
					resultCount = resultCount + 1
				end
			end
			result('r2_burst_client', dust >= 25 and resultCount == 0 and #other == 0,
				string.format('40 fusions sent with 99 dust: %d refused for the dust, %d results%s', dust, resultCount,
					#other > 0 and ('; other messages: ' .. table.concat(other, ' | ')) or ''))
			-- the history of round 2 (E3 dates, E10 convergence rows, E15 texts)
			g_game.sendForgeBrowseHistoryRequest(0)
		end, 40 * 260 + 600)
		return
	end
	local name, send, expected = case[1], case[2], case[3]
	local sentAt = now()
	log('request ' .. name)
	send()
	scheduleEvent(function()
		local refusals = since(sentAt)
		local gotResult = false
		for _, entry in ipairs(forgeResults) do
			if entry.at >= sentAt then
				gotResult = true
			end
		end
		if expected == 'result' then
			result(name .. '_client', gotResult and #refusals == 0, gotResult and 'the forge result arrived' or
				('no result; server said: ' .. table.concat(refusals, ' | ')))
		elseif expected == false then
			result(name .. '_client', #refusals == 0 and not gotResult, #refusals == 0 and 'no refusal' or ('refused: ' .. table.concat(refusals, ' | ')))
		else
			local found = false
			for _, text in ipairs(refusals) do
				if text:sub(1, #expected) == expected then
					found = true
				end
			end
			result(name .. '_client', found and not gotResult, found and ('refused: ' .. expected) or
				('expected "' .. expected .. '", got: ' .. (#refusals > 0 and table.concat(refusals, ' | ') or 'nothing')))
		end
	end, 2400)
end

-- ------------------------------------------------------------------------------------------------- round 3: engine-wide
local talks = {} -- g_game.onTalk: { at, name, mode, message }
local openForges = {} -- g_game.onOpenForge: { at, fusionCount }
local forgeDatas = {} -- g_game.forgeData (0x86): { at }
local balanceChanges = {} -- g_game.onResourcesBalanceChange: { at }
local marketEnters = {} -- g_game.onMarketEnter: { at }
local miscStats = {} -- g_game.onCyclopediaCharacterMiscStats: { at, data }
local expectedPairs

local function countSince(list, from)
	local n = 0
	for _, entry in ipairs(list) do
		if entry.at >= from then
			n = n + 1
		end
	end
	return n
end

local function balance(kind)
	local player = g_game.getLocalPlayer()
	return player and player:getResourceBalance(kind) or -1
end

local round3Cases = {
	-- 101: speech while paralysed: a step sets the walk delay, then a chat line and a spell inside it (#4058)
	function(goAt)
		g_game.walk(Directions.South)
		scheduleEvent(function()
			g_game.talk('forge-suite speech test')
		end, 500)
		scheduleEvent(function()
			g_game.talk('exura ico')
		end, 900)
		scheduleEvent(function()
			local heard = false
			local me = g_game.getCharacterName()
			for _, entry in ipairs(talks) do
				if entry.at >= goAt and entry.name == me and entry.message == 'forge-suite speech test' then
					heard = true
				end
			end
			result('r3_speech_paralysed_client', heard, heard and 'the chat line said in the walk delay arrived (it was dropped)' or
				'the chat line said in the walk delay never came back')
		end, 3000)
	end,
	-- 102: a prey card's and a task point's balance updates must not zero the dust, slivers and cores (e03)
	function(goAt)
		local before
		scheduleEvent(function()
			before = string.format('dust %s, slivers %s, cores %s', tostring(balance(ResourceTypes.FORGE_DUST)),
				tostring(balance(ResourceTypes.FORGE_SLIVER)), tostring(balance(ResourceTypes.FORGE_CORES)))
		end, 400)
		scheduleEvent(function()
			local dust, slivers, cores = balance(ResourceTypes.FORGE_DUST), balance(ResourceTypes.FORGE_SLIVER), balance(ResourceTypes.FORGE_CORES)
			result('r3_balances_after_prey_card', dust == 200 and slivers == 77 and cores == 5,
				string.format('before: %s; after the prey card and the task point: dust %s, slivers %s, cores %s (200, 77, 5 expected: all three became 0)',
					tostring(before), tostring(dust), tostring(slivers), tostring(cores)))
		end, 2600)
	end,
	-- 103: 1,000 gold added in 10 stacks: no forge price table, a few balance messages (e11)
	function(goAt)
		scheduleEvent(function()
			local datas, changes = countSince(forgeDatas, goAt), countSince(balanceChanges, goAt)
			local gold = balance(ResourceTypes.GOLD_EQUIPPED)
			result('r3_item_balance_updates', datas == 0 and changes >= 1 and changes <= 6 and gold == 1000,
				string.format('after 10 stacks: %d forge price tables (was one per stack), %d balance messages (was 11 per stack), gold %s',
					datas, changes, tostring(gold)))
		end, 2800)
	end,
	-- 104: the Cyclopedia's transcendence with tier 2 legs worn (e14): the equipment value arrived as 0
	function(goAt)
		scheduleEvent(function()
			local cyclopedia = modules.game_cyclopedia
			local handler = cyclopedia and cyclopedia.onCyclopediaCharacterMiscStats
			if handler then
				disconnect(g_game, { onCyclopediaCharacterMiscStats = handler })
			end
			g_game.requestCharacterInfo(0, CyclopediaCharacterInfoTypes.Miscstats)
			scheduleEvent(function()
				if handler then
					connect(g_game, { onCyclopediaCharacterMiscStats = handler })
				end
			end, 1500)
		end, 800)
		scheduleEvent(function()
			local entry = miscStats[#miscStats]
			local d = entry and entry.at >= goAt and entry.data
			if not d then
				result('r3_cyclopedia_transcendence', false, 'no misc stats arrived')
				return
			end
			local ok = (d.dodgeBase or 0) > 0 and (d.dodgeWheel or 1) == 0 and (d.dodgeTotal or 0) >= (d.dodgeBase or 0)
			result('r3_cyclopedia_transcendence', ok, string.format('transcendence total %s, equipment %s, bonus %s, wheel %s',
				tostring(d.dodgeTotal), tostring(d.dodgeBase), tostring(d.dodgeBonus), tostring(d.dodgeWheel)))
		end, 3200)
	end,
	-- 105: a forge list past 255 fusable pairs (e03): every one arrives, and the message after it too ("go" itself)
	function(goAt)
		scheduleEvent(function()
			local entry = openForges[#openForges]
			local count = entry and entry.at >= goAt - 1500 and entry.fusionCount
			result('r3_big_forge_list', count ~= nil and expectedPairs ~= nil and count == expectedPairs,
				string.format('the forge list had %s fusable pairs, the server made %s (a one-byte count wrapped past 255)', tostring(count),
					tostring(expectedPairs)))
		end, 1500)
	end,
	-- 106: the dust limit raised from 300 (forgeMaxDust 325, D62), then refused at 325
	function(goAt)
		scheduleEvent(function()
			g_game.forgeRequest(4)
		end, 300)
		scheduleEvent(function()
			g_game.forgeRequest(4)
		end, 4600)
		scheduleEvent(function()
			local found = false
			for _, text in ipairs(since(goAt + 4000)) do
				if text == 'Your dust limit is already at its maximum.' then
					found = true
				end
			end
			result('r3_dust_limit_maximum', found, found and 'refused at 325: "Your dust limit is already at its maximum."' or
				('no refusal at 325: ' .. table.concat(since(goAt + 4000), ' | ')))
		end, 5600)
	end,
	-- 107: the dust maths, server only
	function()
	end,
	-- 108: Soulshanks in the Store inbox: not listed, and a fusion of them refused (e15)
	function(goAt)
		local requestAt
		scheduleEvent(function()
			requestAt = now()
			g_game.forgeRequest(0, false, 34092, 0, 34092, false, false)
		end, 1000)
		scheduleEvent(function()
			local entry = openForges[#openForges]
			local listed = entry and entry.at >= goAt - 1500 and entry.fusionCount
			local refused = #since(requestAt or goAt) > 0
			local resultCount = 0
			for _, r in ipairs(forgeResults) do
				if r.at >= (requestAt or goAt) then
					resultCount = resultCount + 1
				end
			end
			result('r3_store_inbox', listed == 0 and refused and resultCount == 0, string.format('fusion list %s (0 expected), the fusion %s',
				tostring(listed), (refused and resultCount == 0) and 'refused' or 'not refused'))
		end, 3000)
	end,
}

local function onGo(n)
	scheduleEvent(function()
		local ok, err
		if n > 100 then
			ok, err = pcall(round3Cases[n - 100] or function() end, now())
		else
			ok, err = pcall(runCase, n)
		end
		if not ok then
			result('case_' .. n, false, 'error ' .. tostring(err))
		end
	end, 300)
end

-- the history of round 2, newest first: dates in seconds (E3), the convergence fusion "Successful" (E10), a transfer's
-- real costs and receiver (E15)
local function checkHistory(entry)
	local list = entry.list
	local nowSeconds = os.time()
	local dated, badDates = 0, {}
	for _, row in ipairs(list) do
		local seconds = tonumber(row.createdAt)
		if seconds and math.abs(seconds - nowSeconds) <= 900 then
			dated = dated + 1
		else
			badDates[#badDates + 1] = tostring(row.createdAt)
		end
	end
	result('r2_history_dates', #list > 0 and dated == #list, string.format('%d rows, %d dated within 15 minutes of now%s', #list,
		dated, #badDates > 0 and ('; not: ' .. table.concat(badDates, ', ')) or ''))
	local convergence, transferText
	for _, row in ipairs(list) do
		local text = row.description or ''
		if row.actionType == 0 and text:find('(convergence)', 1, true) and not convergence then
			convergence = text
		end
		if row.actionType == 1 and text:lower():find('magma legs', 1, true) and not transferText then
			transferText = text
		end
	end
	result('r2_history_convergence_success', convergence ~= nil and convergence:sub(1, 10) == 'Successful',
		convergence and convergence:sub(1, 60) or 'no convergence fusion row')
	local ok = transferText and transferText:find('100 dust', 1, true) and transferText:find('1 core<', 1, true) and
		transferText:lower():find('second item: magma legs, tier 1', 1, true)
	result('r2_history_transfer_text', ok and true or false, transferText and transferText:gsub('<[^>]+>', ' '):gsub('%s+', ' '):sub(1, 220) or 'no transfer row')
end

-- ------------------------------------------------------------------------------------------------- the end
local function finish(seconds)
	at(seconds, function()
		local pass, fail = 0, 0
		for _, r in ipairs(results) do
			if r.ok then
				pass = pass + 1
			else
				fail = fail + 1
			end
		end
		log(string.format('DONE %d passed, %d failed', pass, fail))
	end)
end

local function runPlan()
	round1()
	-- round 2 runs on the server's "go" messages (onGo); its history check comes about 12 s after the burst started.
	-- The server's timeline: round 2 from T+52, 17 cases 4 s apart, then the burst (forge_suite's DONE after it)
	check(52 + 17 * 4 + 16, 'r2_history', function()
		local entry = histories[#histories]
		if not entry then
			return false, 'no forge history arrived'
		end
		checkHistory(entry)
		return true, string.format('page %d of %d, %d rows', entry.page, entry.lastPage, #entry.list)
	end)
	-- round 3 runs on the server's "go 101".."go 108" from T+140, 6 s apart (its last check about 3 s after go 108)
	finish(140 + 8 * 6 + 6)
	table.sort(plan, function(a, b)
		return a.at < b.at
	end)
	for _, entry in ipairs(plan) do
		scheduleEvent(function()
			local ok, err = pcall(entry.fn)
			if not ok then
				log(string.format('step at %s: error %s', tostring(entry.at), tostring(err)))
			end
		end, math.floor(entry.at * 1000))
	end
end

local function onGameStart()
	if started then
		log('entered the world again')
		return
	end
	started = true
	loginAt = now()
	log('entered the world')
	runPlan()
end

local function pickCharacter(tries)
	local list = rootWidget:recursiveGetChildById('characters')
	if list and list:getChildCount() > 0 and list:isVisible() then
		for _, child in ipairs(list:getChildren()) do
			if child.characterName == cfg.character then
				list:focusChild(child)
				scheduleEvent(function()
					_G.CharacterList.doLogin()
				end, 2000)
				return
			end
		end
		log('FAIL character list: ' .. cfg.character .. ' not in it')
		return
	end
	if tries > 60 then
		log('FAIL character list: never shown')
		return
	end
	scheduleEvent(function()
		pickCharacter(tries + 1)
	end, 500)
end

function LunarisForgeSuite.init()
	local text = g_resources.fileExists('/lunaris_forge_suite/creds.txt') and g_resources.readFileContents('/lunaris_forge_suite/creds.txt')
	if not text or text == '' then
		return -- not a suite run
	end
	local lines = {}
	for line in text:gmatch('[^\r\n]+') do
		lines[#lines + 1] = line
	end
	cfg = { email = lines[1], password = lines[2], character = lines[3] }
	log('start')
	g_settings.set('autoReconnect', false)
	g_settings.save()
	originalWarning = g_logger.warning
	connect(g_game, {
		onGameStart = onGameStart,
		onTextMessage = function(mode, message)
			if type(message) == 'string' then
				texts[#texts + 1] = { at = now(), text = message }
				local n = message:match('^%[forge%-suite%] go (%d+)$')
				if n then
					onGo(tonumber(n))
				end
				local expect = message:match('^%[forge%-suite%] expect (%d+)$')
				if expect then
					expectedPairs = tonumber(expect)
				end
			end
		end,
		onServerError = function(code, text)
			serverErrors[#serverErrors + 1] = { at = now(), code = code, text = tostring(text) }
		end,
		forgeResultData = function(data)
			forgeResults[#forgeResults + 1] = { at = now(), data = data }
		end,
		-- (connected before the forge window's own handler, which rewrites the rows in place: copies of the raw rows)
		onBrowseForgeHistory = function(page, lastPage, count, list)
			local copy = {}
			for i, row in ipairs(list or {}) do
				copy[i] = { createdAt = row.createdAt, actionType = row.actionType, description = row.description, bonus = row.bonus }
			end
			histories[#histories + 1] = { at = now(), page = page, lastPage = lastPage, list = copy }
		end,
		onTalk = function(name, level, mode, message)
			talks[#talks + 1] = { at = now(), name = name, mode = mode, message = message }
		end,
		onOpenForge = function(data)
			openForges[#openForges + 1] = { at = now(), fusionCount = data and data.fusionItems and #data.fusionItems or -1 }
		end,
		forgeData = function()
			forgeDatas[#forgeDatas + 1] = { at = now() }
		end,
		onResourcesBalanceChange = function()
			balanceChanges[#balanceChanges + 1] = { at = now() }
		end,
		onMarketEnter = function()
			marketEnters[#marketEnters + 1] = { at = now() }
		end,
		onCyclopediaCharacterMiscStats = function(data)
			miscStats[#miscStats + 1] = { at = now(), data = data }
		end,
	})
	scheduleEvent(function()
		rootWidget:recursiveGetChildById('accountNameTextEdit'):setText(cfg.email)
		rootWidget:recursiveGetChildById('accountPasswordTextEdit'):setText(cfg.password)
		_G.EnterGame.doLogin()
		pickCharacter(0)
	end, 9000)
end

function LunarisForgeSuite.terminate()
	disconnect(g_game, { onGameStart = onGameStart })
end
