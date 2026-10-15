-- Lunaris Client Exaltation Forge suite, client side (test only, never shipped). Run by
-- deploy/ltc/feasibility/forge-run.ps1 together with the server helper deploy/tests/p4_forge_suite.lua (same seconds,
-- counted from entering the world). It logs in as "Forge Tester" (credentials from a temporary creds.txt) and checks the
-- forge window against what the server sent and did. Lines "[FORGE] PASS/FAIL name: detail", then "[FORGE] DONE".
-- Round 1 (the crash the owner hit, C1): every item picture in every tab of the forge window is clicked in every control
-- mode (Left Smart-Click, Classic Controls with loot on the right or the left button, Regular Controls). OTClient 4.1
-- calls g_game.move with no position for an item drawn in a window, and its C++ then corrupts the heap on Windows: a
-- build without the fix closes at the first such click. "[FORGE] REALCLICK x y" asks the runner for a real mouse click
-- (posted to the window), so the same click also goes through the client's own input path.
-- Rounds 2 and 3: our engine's forge fixes, with requests a modified client could send. Round 4: the window's own fixes
-- (forge-window.diff), the window worked as a player works it.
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
	-- (before the server first opens the forge at T+4: what the login brought. The forge's data message comes in the login
	-- messages, before the module's game start runs; its handler missed it, so the window showed defaults)
	check(3, 'r1_login_forge_data', function()
		local c = F()
		local conv = c and c.conversion
		return conv ~= nil and conv.dustLimitKnown == true and conv.dustCap == 325 and c.exactPrices ~= nil, string.format(
			'at login: dust limit known %s (%s), its maximum %s (325 expected), exact prices %s', tostring(conv and conv.dustLimitKnown),
			tostring(conv and conv.dustMax), tostring(conv and conv.dustCap), tostring(c and c.exactPrices ~= nil))
	end)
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
	-- 105: the dust limit raised from 300 (forgeMaxDust 325, D62), then refused at 325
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
	-- 106: the dust maths, server only
	function()
	end,
	-- 107: Soulshanks in the Store inbox: not listed, and a fusion of them refused (e15)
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
	-- 108: a forge list past 255 fusable pairs (e03): every one arrives, and the message after it too ("go" itself). Last of
	-- round 3: the window takes a few seconds to show 300 pairs (OTClient's HTML makes a part for each), which delays the
	-- client's next steps (it once made the dust limit case miss its moment)
	function(goAt)
		scheduleEvent(function()
			local entry
			for i = #openForges, 1, -1 do
				if openForges[i].fusionCount > 255 then
					entry = openForges[i]
					break
				end
			end
			local count = entry and entry.fusionCount
			result('r3_big_forge_list', count ~= nil and expectedPairs ~= nil and count == expectedPairs,
				string.format('the forge list had %s fusable pairs, the server made %s (a one-byte count wrapped past 255); the window took about %.1f s to show them',
					tostring(count), tostring(expectedPairs), entry and math.max(0, (goAt - 300 - entry.at) / 1000) or -1))
		end, 1500)
	end,
}

-- ------------------------------------------------------------------------------------------------- round 4: the window
-- The Lunaris Client's own forge fixes (deploy/ltc/fixes/forge-window.diff, cyclopedia-forge-values.diff): the window is
-- worked as a player works it (its own tab, select, Convergence box and action functions, the side button), so the
-- requests are the window's; the server checks what they changed (p4_forge_suite.lua round 4).
local mem = {}
local historyRequests = {}

-- a step of a case, some seconds after its "go" (an error is a failed check of that case)
local function after(name, seconds, fn)
	scheduleEvent(function()
		local ok, err = pcall(fn)
		if not ok then
			result(name, false, 'error ' .. tostring(err))
		end
	end, math.floor(seconds * 1000))
end

local function findEntry(list, id, tier)
	for _, item in ipairs(list or {}) do
		if item.id == id and item.tier == tier then
			return item
		end
	end
	return nil
end

-- the message boxes on screen: { widget, title, text }
local function messageBoxes()
	local list = {}
	for _, child in ipairs(rootWidget:getChildren()) do
		local title, content = child:getChildById('title'), child:getChildById('content')
		if child:isVisible() and title and content and child:getChildById('holder') then
			list[#list + 1] = { widget = child, title = title:getText(), text = content:getText() }
		end
	end
	return list
end

local function closeMessageBoxes()
	for _, box in ipairs(messageBoxes()) do
		box.widget:destroy()
	end
end

-- a shown widget under root whose text holds this
local function findText(root, text)
	local found
	local function walk(w)
		for _, child in ipairs(w:getChildren()) do
			if found then
				return
			end
			if child:isVisible() then
				if child:getText():find(text, 1, true) then
					found = child
					return
				end
				walk(child)
			end
		end
	end
	if root then
		walk(root)
	end
	return found
end

-- the forge window's text, as the wheel suite checks its window: wider than its box, past the window's edge, or under
-- a part drawn after it; by size (1280 x 800, 1020 x 644), with a picture (forge_<picture>.png, collected by the runner)
local layoutSets = {}
local function textSpan(widget)
	local rect, size = widget:getRect(), widget:getTextSize()
	local width = (size and size.width > 0) and size.width or rect.width
	local align, offset = widget:getTextAlign(), widget:getTextOffset()
	local x = rect.x + offset.x
	if math.floor(align / AlignHorizontalCenter) % 2 == 1 then
		x = rect.x + math.floor((rect.width - width) / 2)
	elseif math.floor(align / AlignRight) % 2 == 1 then
		x = rect.x + rect.width - width
	end
	return x, width, rect
end
local function clipTo(a, b)
	local x, y = math.max(a.x, b.x), math.max(a.y, b.y)
	local right, bottom = math.min(a.x + a.width, b.x + b.width), math.min(a.y + a.height, b.y + b.height)
	return { x = x, y = y, width = math.max(0, right - x), height = math.max(0, bottom - y) }
end
local function overlaps(a, b)
	return a.width > 0 and a.height > 0 and b.width > 0 and b.height > 0 and a.x < b.x + b.width and b.x < a.x + a.width
		and a.y < b.y + b.height and b.y < a.y + a.height
end
local function paints(w)
	if w:getText() ~= '' or w:getImageSource() ~= '' then
		return true
	end
	local class = w:getClassName()
	if class == 'UIItem' or class == 'UICreature' then
		return true
	end
	local colour = w:getBackgroundColor()
	return colour ~= nil and (colour.a or 0) > 0
end
local function describe(w)
	local id = w:getId()
	if id ~= '' and not id:find('^widget%d+$') then
		return id
	end
	if w:getText() ~= '' then
		return w:getClassName() .. ' "' .. w:getText():sub(1, 20) .. '"'
	end
	local source = w:getImageSource()
	return w:getClassName() .. (source ~= '' and (' ' .. (source:match('[^/]+$') or source)) or '')
end
local function checkLayout(set, picture, root)
	local L = layoutSets[set] or { issues = {}, texts = 0, pictures = 0 }
	layoutSets[set] = L
	local function issue(text)
		L.issues[#L.issues + 1] = picture .. ': ' .. text
	end
	if not root or root:isDestroyed() or not root:isVisible() then
		issue('not shown')
		return
	end
	L.pictures = L.pictures + 1
	L.screen = rootWidget:getSize()
	local frame = root:getRect()
	if frame.x < 0 or frame.y < 0 or frame.x + frame.width > L.screen.width or frame.y + frame.height > L.screen.height then
		issue(string.format('the window (%dx%d at %d,%d) is not all on the screen (%dx%d)', frame.width, frame.height, frame.x,
			frame.y, L.screen.width, L.screen.height))
	end
	local edge = frame.x + frame.width - 6 -- (inside the window's frame)
	local all, count = {}, 0
	local function walk(w, clip)
		count = count + 1
		local rect = w:getRect()
		local entry = { w = w, order = count, rect = rect, clip = clip, seen = clipTo(rect, clip) }
		all[#all + 1] = entry
		local inner = w:isClipping() and clipTo(rect, clip) or clip
		for _, child in ipairs(w:getChildren()) do
			if child:isVisible() then
				walk(child, inner)
			end
		end
		entry.last = count
	end
	walk(root, frame)
	for _, e in ipairs(all) do
		local text = e.w:getText()
		if text ~= '' and e.w:getClassName() ~= 'UITextEdit' then
			L.texts = L.texts + 1
			local x, width, rect = textSpan(e.w)
			local label = '"' .. (text:gsub('\n', ' ')):sub(1, 40) .. '"'
			if width > rect.width + 1 then
				issue(string.format('%s is wider than its box (%d > %d px)', label, width, rect.width))
			elseif x + width > edge then
				issue(string.format('%s runs past the window edge by %d px', label, x + width - edge))
			end
			local span = clipTo({ x = x, y = rect.y, width = width, height = rect.height }, e.clip)
			if span.width > 0 and span.height > 0 then
				for _, o in ipairs(all) do
					-- (chat D, 2026-10-15: two texts are compared by their letters' rows, 3 rows into the font's 15-row box and 10
					-- tall: CipSoft's lines are 13 rows apart, so two lines' boxes always share 2 rows while their letters
					-- never touch; a text over a picture or a box is checked by its whole box as before)
					local mine, other = span, o.seen
					if o.w:getText() ~= '' then
						mine = { x = span.x, y = span.y + 3, width = span.width, height = math.max(1, span.height - 5) }
						other = { x = other.x, y = other.y + 3, width = other.width, height = math.max(1, other.height - 5) }
					end
					if o.order > e.last and overlaps(mine, other) and paints(o.w) then
						issue(string.format('%s runs under %s', label, describe(o.w)))
						break
					end
				end
			end
		end
	end
	pcall(g_app.doScreenshot, 'forge_' .. picture .. '.png')
end

-- (chat D, 2026-10-15, part D2) CipSoft's places, measured on the owner's pictures of the Standard Client
-- (deploy\out\playtest-b\std-d2\forge-*.png, the window 500 x 436): each part window-relative, within 1 px; a box by its
-- place and size, a text by its words and its box's corner, the scrollbar by its class. The tabs' words only in a build
-- with CipSoft's tab icons (build-ltc.ps1 step 5c); the open tab's word 1 px right and down, as CipSoft presses it.
local CIP_COMMON = {
	{ 'box', 16, 70, 468, 313 }, { 'box', 16, 388, 468, 2 }, { 'box', 16, 400, 130, 20 }, { 'box', 151, 400, 78, 20 },
	{ 'box', 234, 400, 52, 20 }, { 'box', 291, 400, 52, 20 }, { 'text', 'Close', 441, 400 },
}
local CIP_TABS = { { 'fusion', 'Fusion', 31, 40 }, { 'transfer', 'Transfer', 147, 40 }, { 'conversion', 'Conversion', 263, 40 },
	{ 'history', 'History', 379, 40 } }
local CIP_PLACES = {
	fusion = { { 'box', 16, 70, 468, 111 }, { 'text', 'Select Item For Fusion', 16, 71 }, { 'box', 23, 92, 166, 83 },
		{ 'box', 16, 186, 468, 117 }, { 'text', 'Further Items Needed For Fusion', 16, 187 }, { 'text', 'Success Rate:', 164, 207 },
		{ 'text', 'Tier Loss:', 164, 260 }, { 'box', 349, 208, 128, 66 } },
	transfer = { { 'box', 16, 70, 468, 111 }, { 'text', 'Select Items for the Transfer', 16, 71 }, { 'box', 23, 92, 166, 83 },
		{ 'box', 312, 92, 166, 83 }, { 'box', 16, 186, 468, 117 }, { 'text', 'Transfer Requirements', 16, 187 },
		{ 'box', 349, 208, 128, 66 } },
	conversion = { { 'text', 'Convert Dust', 16, 71 }, { 'text', 'Convert Slivers', 174, 71 }, { 'text', 'Increase Dust Limit', 331, 71 } },
	history = { { 'box', 16, 70, 468, 288 }, { 'text', 'Date', 18, 70 }, { 'text', 'Action', 168, 70 },
		{ 'text', 'Details', 263, 70 }, { 'box', 17, 71, 149, 15 }, { 'box', 166, 71, 95, 15 },
		{ 'box', 261, 71, 210, 15 }, { 'scrollbar', 471, 71, 12, 286 } },
}
local cipSets = {}
local function checkCip(set, tab, root)
	local C = cipSets[set] or { issues = {}, parts = 0, tabs = 0 }
	cipSets[set] = C
	local function issue(text)
		C.issues[#C.issues + 1] = tab .. ': ' .. text
	end
	if not root or root:isDestroyed() or not root:isVisible() then
		issue('not shown')
		return
	end
	local base = root:getRect()
	if math.abs(base.width - 500) > 1 or math.abs(base.height - 436) > 1 then
		issue(string.format('the window is %dx%d, CipSoft\'s 500x436', base.width, base.height))
	end
	local all = {}
	local function walk(w)
		for _, child in ipairs(w:getChildren()) do
			if child:isVisible() then
				all[#all + 1] = child
				walk(child)
			end
		end
	end
	walk(root)
	local function near(r, x, y, w, h)
		return math.abs(r.x - base.x - x) <= 1 and math.abs(r.y - base.y - y) <= 1 and (not w or math.abs(r.width - w) <= 1)
			and (not h or math.abs(r.height - h) <= 1)
	end
	local function has(part)
		for _, w in ipairs(all) do
			local r = w:getRect()
			if part[1] == 'text' then
				if w:getText() == part[2] and near(r, part[3], part[4]) then
					return true
				end
			elseif part[1] == 'scrollbar' then
				if w:getClassName() == 'UIScrollBar' and near(r, part[2], part[3], part[4], part[5]) then
					return true
				end
			elseif near(r, part[2], part[3], part[4], part[5]) then
				return true
			end
		end
		return false
	end
	local function look(part)
		C.parts = C.parts + 1
		if not has(part) then
			issue(part[1] == 'text' and string.format('"%s" not at %d,%d', part[2], part[3], part[4])
				or string.format('no %s %dx%d at %d,%d', part[1], part[4], part[5], part[2], part[3]))
		end
	end
	for _, part in ipairs(CIP_COMMON) do
		look(part)
	end
	for _, part in ipairs(CIP_PLACES[tab] or {}) do
		look(part)
	end
	if F().cipTabs then
		C.tabs = C.tabs + 1
		for _, t in ipairs(CIP_TABS) do
			local pressed = t[1] == tab and 1 or 0
			look({ 'text', t[2], t[3] + pressed, t[4] + pressed })
		end
	end
end

-- every text a tab's description box can show, whatever the mouse is over (client chat 3, 2026-10-07: the transfer
-- page's hover text ran out of its box, and only showed in the layout pictures when the mouse the client last saw lay on
-- the donor list): the window's own Helpers.handleDescription for each hover of that tab and each state that changes the
-- words (convergence, the core boxes ticked, an item chosen, enough resources), on a copy of the window's data
local DESCRIPTION_KINDS = {
	fusion = { 'fusion-select-item', 'fusion-preview-item', 'fusion-cost-dust', 'fusion-improve-chance', 'fusion-reduce-loss',
		'fusion-forge-action' },
	transfer = { 'transfer-donors-items', 'transfer-cost-donor-item', 'transfer-convergence', 'transfer-cost-receiver-item',
		'transfer-cost-donor-preview', 'transfer-cost-dust', 'transfer-cost-exalted-core', 'transfer-forge-action' },
	conversion = { 'convert-dust', 'convert-dust-cost', 'convert-sliver', 'convert-sliver-cost', 'increase-dust-limit',
		'increase-dust-limit-cost' },
}
local function copyTable(t)
	if type(t) ~= 'table' then
		return t
	end
	local out = {}
	for k, v in pairs(t) do
		out[k] = copyTable(v)
	end
	return out
end
local function descriptionTexts(c, tab)
	local helpers = modules.game_forge and modules.game_forge.Helpers
	local texts, seen = {}, {}
	if not helpers or not helpers.handleDescription then
		return texts
	end
	for _, convergence in ipairs({ false, true }) do
		for _, ticked in ipairs({ false, true }) do
			for _, chosen in ipairs({ false, true }) do
				for _, rich in ipairs({ false, true }) do
					for _, kind in ipairs(DESCRIPTION_KINDS[tab]) do
						local d = { description = '', conversion = copyTable(c.conversion) or {}, transfer = copyTable(c.transfer) or {},
							fusion = copyTable(c.fusion) or {}, currentDust = rich and 99999 or 0, currentSlivers = rich and 99999 or 0,
							currentExaltedCores = rich and 99999 or 0 }
						-- (the window's own numbers where it has them; long ones where it has none)
						d.conversion.necessaryDustToSliver = d.conversion.necessaryDustToSliver or 60
						d.conversion.dustToSliver = d.conversion.dustToSliver or 3
						d.conversion.sliverToCore = d.conversion.sliverToCore or 50
						d.conversion.dustMax = d.conversion.dustMax or 9999
						d.conversion.dustMaxIncreaseCost = d.conversion.dustMaxIncreaseCost or 9999
						d.fusion.chanceBase, d.fusion.chanceImproved = d.fusion.chanceBase or 50, d.fusion.chanceImproved or 15
						d.fusion.reduceTierLoss = d.fusion.reduceTierLoss or 50
						d.transfer.isConvergence, d.fusion.isConvergence = convergence, convergence
						d.fusion.chanceImprovedChecked, d.fusion.reduceTierLossChecked = ticked, ticked
						local id = chosen and 1 or -1
						d.transfer.selected = { id = id, tier = chosen and 10 or 0 }
						d.transfer.selectedTarget = { id = id }
						d.fusion.selected, d.fusion.selectedTarget = { id = id }, { id = id }
						d.transfer.canTransfer, d.fusion.canFusion = rich, rich
						local ok = pcall(helpers.handleDescription, d, kind)
						if ok and type(d.description) == 'string' and d.description ~= '' and not seen[d.description] then
							seen[d.description] = true
							texts[#texts + 1] = d.description
						end
					end
				end
			end
		end
	end
	return texts
end
-- the tab's description box with this text in it, and where its words reach: inside the box's padding. The box the tab
-- shows, of the window's copies (each tab has its own; findWidget gives the first in OTClient's class index, which lists
-- them backwards: HtmlNode::rebuildIndexes), and the words where OTClient puts them: in a text of their own inside the
-- box (the box's own text stays empty), which gets the whole width of its parent from where the padding starts
local descriptionSets = {}
local function checkDescription(set, tab, text)
	local D = descriptionSets[set] or { issues = {}, texts = 0, past = 0, tabs = {} }
	descriptionSets[set] = D
	local c = F()
	local label = '"' .. text:sub(1, 30) .. '"'
	local all = c and c.ui and not c.ui:isDestroyed() and c:findWidgets(tab == 'conversion' and '.description' or '.transfer-description') or {}
	local shown = {}
	for _, w in ipairs(all) do
		if w:isVisible() then
			shown[#shown + 1] = w
		end
	end
	if #shown ~= 1 then
		D.issues[#D.issues + 1] = string.format('%s: %d of its %d boxes shown (tab %s)', tab, #shown, #all, tostring(c and c.currentTab))
		return
	end
	local box, words = shown[1], nil
	local function find(w)
		if words then
			return
		end
		if w:getText() == text then
			words = w
			return
		end
		for _, child in ipairs(w:getChildren()) do
			find(child)
		end
	end
	find(box)
	if not words then
		D.issues[#D.issues + 1] = string.format('%s: %s not in its box', tab, label)
		return
	end
	D.texts = D.texts + 1
	D.tabs[tab] = (D.tabs[tab] or 0) + 1
	local inside, rect, size = box:getPaddingRect(), words:getRect(), words:getTextSize()
	local right = rect.x + size.width - (inside.x + inside.width)
	local below = rect.y + size.height - (inside.y + inside.height)
	if right > 0 or below > 0 then
		D.past = D.past + 1
		D.issues[#D.issues + 1] = string.format('%s: %s reaches %d px right and %d px down past the inside of its %dx%d box (%dx%d words)',
			tab, label, math.max(right, 0), math.max(below, 0), box:getWidth(), box:getHeight(), size.width, size.height)
	end
end

local function forgePanel(class)
	local c = F()
	return c and c.ui and not c.ui:isDestroyed() and c:findWidget(class) or nil
end

-- a known engine race (the tracker's finding "the forge's fusion rows are now and then laid out before their styles",
-- client chat 3, 2026-10-07): OTClient now and then lays the fusion panel's success and tier-loss rows out before the
-- stylesheet reaches their parts, and never again, which leaves their texts over each other in the fusion picture (in
-- two of four runs at 2560 x 1400 that day). Counted apart, so every other problem still fails; remove this with its fix
local KNOWN_FUSION_ROW_TEXTS = { ['Success Rate:'] = true, ['Tier Loss:'] = true, ['Improve to 65%'] = true,
	['Reduce to 50%'] = true, ['1'] = true, ['50%'] = true, ['65%'] = true, ['100%'] = true }
local function knownFusionRowIssue(issue)
	local text = issue:match('^size_%d+_fusion: "([^"]*)" runs under ')
	return text ~= nil and KNOWN_FUSION_ROW_TEXTS[text] == true
end

-- the forge window as the server's last forge list shows it: a result window open (a real request's) keeps the old
-- lists until it is closed, as a player closes it
local function freshWindow()
	local c = F()
	closeMessageBoxes()
	if c.showResult or c.showBonus or c.waitingForResult then
		c.waitingForResult = false
		c:closeResult()
	end
	if not forgeWindow() and c.rawOpenForgeData then
		modules.game_forge.onOpenForge(c.rawOpenForgeData)
	end
end

local round4Cases = {
	-- 201: a tier 7 fusion at its exact price, 2,500,000,000 (C2: it arrived cut to 32 bits), sent by the window
	function(goAt)
		local c, name = F(), 'r4_exact_price_fusion'
		freshWindow()
		after(name, 0.4, function()
			c:toggleFusionMenu()
			setConvergence(false, false)
		end)
		after(name, 0.9, function()
			local item = findEntry(c.fusion.currentList, 34092, 7)
			if item then
				c.fusion.handleSelect(item)
			end
			local ok = item ~= nil and c.rawPrice == 2500000000 and c.formattedPrice == '2,500,000,000' and c.fusion.canFusion == true
				and c.rawCurrentGold >= 20000000000
			result(name .. '_window', ok, string.format('tier 7 Soulshanks %s: price %s (%s), the button %s, gold seen %s',
				item and 'chosen' or 'not listed', tostring(c.rawPrice), tostring(c.formattedPrice),
				c.fusion.canFusion and 'ready' or 'not ready', comma_value(c.rawCurrentGold)))
			mem.sentAt = now()
			c:forgeAction(false)
		end)
		after(name, 4, function()
			local got = countSince(forgeResults, mem.sentAt or goAt)
			result(name .. '_sent', got == 1, string.format('%d forge result%s for the window\'s request', got, got == 1 and '' or 's'))
		end)
	end,
	-- 202: a convergence transfer from a tier 6 donor at 5,250,000,000 (C2), 25 cores, sent by the window
	function(goAt)
		local c, name = F(), 'r4_exact_price_convergence_transfer'
		freshWindow()
		after(name, 0.4, function()
			c:toggleTransferMenu()
		end)
		after(name, 0.8, function()
			setConvergence(true, true)
		end)
		after(name, 1.3, function()
			local donor = findEntry(c.transfer.currentList.donors, 28720, 6)
			if donor then
				c.transfer.handleSelect(donor)
			end
			mem.donor = donor ~= nil
		end)
		after(name, 1.8, function()
			local receiver
			for _, item in ipairs(c.transfer.currentList.receivers or {}) do
				if item.id == 34097 and item.slot == c.transfer.selected.slot then
					receiver = item
				end
			end
			if receiver then
				c:handleSelectTarget(receiver, true)
			end
			local ok = mem.donor and receiver ~= nil and c.rawPrice == 5250000000 and c.transfer.canTransfer == true and
				c.transfer.necessaryExaltedCores == 25
			result(name .. '_window', ok, string.format('Falcon Greaves tier 6 %s, Soulwalkers %s: price %s, cores %s, the button %s',
				mem.donor and 'chosen' or 'not listed', receiver and 'chosen' or 'not offered', comma_value(c.rawPrice),
				tostring(c.transfer.necessaryExaltedCores), c.transfer.canTransfer and 'ready' or 'not ready'))
			mem.sentAt = now()
			c:forgeAction(true)
		end)
		after(name, 4.5, function()
			local got = countSince(forgeResults, mem.sentAt or goAt)
			result(name .. '_sent', got == 1, string.format('%d forge result%s for the window\'s request', got, got == 1 and '' or 's'))
			setConvergence(true, false)
		end)
	end,
	-- 203: the side button away from a forge (D62, real Tibia since 14.10): conversion and history work, the Fusion and
	-- Transfer tabs say a forge is needed
	function(goAt)
		local c, name = F(), 'r4_remote_window'
		freshWindow()
		after(name, 0.3, function()
			if forgeWindow() then
				c:hide()
			end
			c:toggle() -- (the side button's own call)
		end)
		after(name, 1.2, function()
			mem.remote = { shown = forgeWindow() ~= nil, remote = c.remote, tab = c.currentTab }
			c:toggleFusionMenu()
		end)
		after(name, 1.8, function()
			local w = forgeWindow()
			mem.remote.notice = findText(w, 'need an exaltation forge') ~= nil
			mem.remote.fusionGrid = findText(w, 'Select Item For Fusion') ~= nil
			c:toggleTransferMenu()
		end)
		after(name, 2.3, function()
			local w = forgeWindow()
			mem.remote.transferNotice = findText(w, 'need an exaltation forge') ~= nil
			c:toggleConversionMenu()
		end)
		after(name, 2.7, function()
			c.conversion.toggle(2) -- (exactly 60 dust: it asked for more than 60)
		end)
		after(name, 3.2, function()
			mem.historyAt = now()
			c:toggleHistoryMenu()
		end)
		after(name, 4.4, function()
			local r = mem.remote
			local history = countSince(histories, mem.historyAt or goAt) > 0
			local ok = r.shown and r.remote == true and r.tab == 'conversion' and r.notice and not r.fusionGrid and r.transferNotice and history
			result(name .. '_client', ok, string.format('window %s on the %s tab (remote %s); Fusion tab: notice %s, item list %s; Transfer tab: notice %s; history %s',
				r.shown and 'open' or 'not open', tostring(r.tab), tostring(r.remote), tostring(r.notice), tostring(r.fusionGrid),
				tostring(r.transferNotice), history and 'arrived' or 'not arrived'))
			c:hide()
		end)
	end,
	-- 204: the side button turns gold while the dust is at its limit (real Tibia since 13.11)
	function()
		local name = 'r4_dust_full_glow'
		local function glow()
			local button = modules.game_forge.ForgeButton
			local child = button and button:getChildById('lunarisDustFull')
			return child ~= nil and child:isVisible(), button and button:getTooltip() or 'no button'
		end
		after(name, 1.5, function()
			local on, tip = glow()
			result(name .. '_on', on, string.format('dust %d of %d: highlight %s ("%s")', balance(ResourceTypes.FORGE_DUST),
				F().conversion.dustMax or -1, on and 'shown' or 'not shown', tip))
		end)
		after(name, 4.5, function()
			local on, tip = glow()
			result(name .. '_off', not on, string.format('dust %d of %d: highlight %s ("%s")', balance(ResourceTypes.FORGE_DUST),
				F().conversion.dustMax or -1, on and 'still shown' or 'gone', tip))
			if forgeWindow() then
				F():hide()
			end
		end)
	end,
	-- 205: a convergence fusion of two different legs, one copy each (C3: it asked for two copies of the partner), the
	-- boots and the first item itself refused as partners; sent by the window
	function(goAt)
		local c, name = F(), 'r4_convergence_pair'
		freshWindow()
		after(name, 0.4, function()
			c:toggleFusionMenu()
		end)
		after(name, 0.8, function()
			setConvergence(false, true)
		end)
		after(name, 1.3, function()
			local first = findEntry(c.fusion.currentList, 34092, 0)
			if first then
				c.fusion.handleSelect(first)
			end
			mem.first = first ~= nil
		end)
		after(name, 1.8, function()
			local boots, same, partner = findEntry(c.fusion.convergenceItems, 34097, 0), findEntry(c.fusion.convergenceItems, 34092, 0),
				findEntry(c.fusion.convergenceItems, 34093, 0)
			local refused = {}
			for label, item in pairs({ boots = boots, itself = same }) do
				if item then
					c:handleSelectTarget(item, false)
					if c.fusion.canFusion then
						refused[#refused + 1] = label .. ' accepted'
					end
				end
			end
			if partner then
				c:handleSelectTarget(partner, false)
			end
			local ok = mem.first and boots ~= nil and same ~= nil and partner ~= nil and #refused == 0 and c.fusion.canFusion == true and
				c.rawPrice == 55000000
			result(name .. '_window', ok, string.format('Soulshanks %s; Soulwalkers (boots) and Soulshanks itself %s; Soulstrider: the button %s, price %s',
				mem.first and 'chosen' or 'not listed', #refused == 0 and 'refused as partners' or table.concat(refused, ', '),
				c.fusion.canFusion and 'ready' or 'not ready', comma_value(c.rawPrice)))
			mem.sentAt = now()
			c:forgeAction(false)
		end)
		after(name, 4.5, function()
			local got = countSince(forgeResults, mem.sentAt or goAt)
			result(name .. '_sent', got == 1, string.format('%d forge result%s for the window\'s request', got, got == 1 and '' or 's'))
			setConvergence(false, false)
		end)
	end,
	-- 206: 129 dust: no convergence fusion (130) or convergence transfer (160) offered (C3: it checked 100)
	function()
		local c, name = F(), 'r4_convergence_dust'
		freshWindow()
		after(name, 0.4, function()
			c:toggleFusionMenu()
		end)
		after(name, 0.8, function()
			setConvergence(false, true)
		end)
		after(name, 1.3, function()
			local first, partner = findEntry(c.fusion.currentList, 34092, 0), findEntry(c.fusion.convergenceItems, 34093, 0)
			if first and partner then
				c.fusion.handleSelect(first)
				c:handleSelectTarget(partner, false)
			end
			mem.fusion = { listed = first ~= nil and partner ~= nil, ready = c.fusion.canFusion }
			setConvergence(false, false)
			c:toggleTransferMenu()
		end)
		after(name, 1.9, function()
			setConvergence(true, true)
		end)
		after(name, 2.4, function()
			local donor = findEntry(c.transfer.currentList.donors, 28720, 2)
			local receiver
			if donor then
				c.transfer.handleSelect(donor)
				for _, item in ipairs(c.transfer.currentList.receivers or {}) do
					if item.id == 34097 then
						receiver = item
					end
				end
			end
			if receiver then
				c:handleSelectTarget(receiver, true)
			end
			local f = mem.fusion
			local ok = f.listed and not f.ready and donor ~= nil and receiver ~= nil and not c.transfer.canTransfer
			result(name .. '_window', ok, string.format('129 dust: convergence fusion %s, convergence transfer %s',
				f.listed and (f.ready and 'offered' or 'not offered') or 'items not listed',
				(donor and receiver) and (c.transfer.canTransfer and 'offered' or 'not offered') or 'items not listed'))
			setConvergence(true, false)
		end)
	end,
	-- 207: a refusal while the window waits: the forge's own message box (not the reward wall's, whose handler stayed
	-- connected after it closed), the window closed by the server, the waiting over (C3)
	function()
		local c, name = F(), 'r4_refusal_box'
		freshWindow()
		after(name, 0.3, function()
			if modules.game_rewardwall and modules.game_rewardwall.show then
				modules.game_rewardwall.show()
			end
		end)
		after(name, 1.0, function()
			if modules.game_rewardwall and modules.game_rewardwall.hide then
				modules.game_rewardwall.hide() -- (no argument: as the wall hides itself for its own boxes)
			end
			if not forgeWindow() and c.rawOpenForgeData then
				modules.game_forge.onOpenForge(c.rawOpenForgeData)
			end
		end)
		after(name, 1.5, function()
			mem.windowBefore = forgeWindow() ~= nil
			c.waitingForResult = true -- (as after the window's own request)
			g_game.forgeRequest(0, false, 34092, 0, 34093, false, false)
		end)
		after(name, 3.5, function()
			local boxes = messageBoxes()
			local texts = {}
			local forgeBox = false
			for _, box in ipairs(boxes) do
				texts[#texts + 1] = box.title .. ': ' .. box.text
				if box.title == 'Exaltation Forge' and box.text == 'A fusion needs two items of the same kind and tier.' then
					forgeBox = true
				end
			end
			local wall = modules.game_rewardwall and modules.game_rewardwall.rewardWallController
			local wallShown = wall and wall.ui and not wall.ui:isDestroyed() and wall.ui:isVisible() or false
			local ok = mem.windowBefore and forgeBox and #boxes == 1 and not forgeWindow() and not c.waitingForResult and not wallShown
			result(name, ok, string.format('boxes: %s; forge window %s; waiting %s; reward wall %s', #texts > 0 and table.concat(texts, ' | ') or 'none',
				forgeWindow() and 'still open' or 'closed', tostring(c.waitingForResult), wallShown and 'shown' or 'not shown'))
			closeMessageBoxes()
		end)
	end,
	-- 208: the history's pages: the server counts from 0 (C4: page 2 of 2 could not be reached); 20 old rows were put in
	-- before the login (forge-run.ps1)
	function()
		local c, name = F(), 'r4_history_pages'
		local states = {}
		local function state()
			local h = c.history
			states[#states + 1] = string.format('%d/%d%s%s', h.currentPage, h.lastPage, h.showPreviousButton and ' <' or '', h.showNextButton and ' >' or '')
		end
		historyRequests = {}
		local original = g_game.sendForgeBrowseHistoryRequest
		g_game.sendForgeBrowseHistoryRequest = function(page)
			historyRequests[#historyRequests + 1] = page
			return original(page)
		end
		after(name, 0.3, function()
			c:toggleHistoryMenu()
		end)
		after(name, 1.3, function()
			state()
			c.history.onHistoryNextPage()
		end)
		after(name, 2.3, function()
			state()
			c.history.onHistoryNextPage()
		end)
		after(name, 3.3, function()
			state()
			c.history.onHistoryPreviousPage()
		end)
		after(name, 4.3, function()
			state()
			g_game.sendForgeBrowseHistoryRequest = original
			local last = c.history.lastPage
			local want = { '1/' .. last .. ' >', '2/' .. last .. ' < >', '3/' .. last .. ' <' .. (last > 3 and ' >' or ''), '2/' .. last .. ' < >' }
			local ok = last >= 3 and table.concat(states, ',') == table.concat(want, ',') and table.concat(historyRequests, ',') == '0,1,2,1'
			result(name, ok, string.format('pages shown %s (requests %s; %d pages)', table.concat(states, ', '), table.concat(historyRequests, ','), last))
			-- the page sums alone: one page, and the last of two
			local b = modules.game_forge.onBrowseForgeHistory
			b(0, 1, 0, {})
			local one = string.format('%d/%d %s %s', c.history.currentPage, c.history.lastPage, tostring(c.history.showPreviousButton), tostring(c.history.showNextButton))
			b(1, 2, 0, {})
			local two = string.format('%d/%d %s %s', c.history.currentPage, c.history.lastPage, tostring(c.history.showPreviousButton), tostring(c.history.showNextButton))
			result(name .. '_counts', one == '1/1 false false' and two == '2/2 true false', 'one page: ' .. one .. '; the last of two: ' .. two)
		end)
	end,
	-- 209: the result window for each fusion bonus and a transfer (C4: bonuses 5 to 8 had no text or picture, the text
	-- always said transfer)
	function()
		local c, name = F(), 'r4_result_window'
		local function fusion(bonus)
			return { actionType = 0, convergence = false, success = bonus ~= 8, leftItemId = 34092, leftTier = 3, rightItemId = 34092,
				rightTier = bonus == 7 and 5 or 4, bonus = bonus, coreCount = 1 }
		end
		-- bonus: picture, its tier, the text's start
		local want = {
			[0] = { -1, 0, '' }, [1] = { 37160, 0, 'Near! The 100 dust' }, [2] = { 37110, 0, 'Fantastic! The 1 exalted core you used\nwas not' },
			[3] = { 3031, 0, 'Awesome! The 8,000,000 gold you paid' }, [4] = { 34092, 2, 'What luck! The second item was kept\nwith one tier less' },
			[5] = { 34092, 3, 'What luck! The second item was kept\nwith its tier' }, [6] = { 34092, 4, 'What luck! The second item was kept\nand gained a tier' },
			[7] = { 34092, 5, 'Amazing! Your item gained' }, [8] = { 34092, 3, 'Lucky! The second item' },
		}
		freshWindow()
		after(name, 0.3, function()
			local bad = {}
			c.requestPrice = 8000000 -- (as after the window's request of a tier 0 class 4 fusion)
			for bonus = 0, 8 do
				modules.game_forge.forgeResultData(fusion(bonus))
				local r, w = c.result, want[bonus]
				local label = r.bonusLabel or ''
				if r.title ~= 'Fusion Result' or r.bonusItem ~= w[1] or (r.bonusTier or 0) ~= w[2] or (w[3] ~= '' and label:sub(1, #w[3]) ~= w[3]) then
					bad[#bad + 1] = string.format('bonus %d: "%s", item %s tier %s, "%s"', bonus, tostring(r.title), tostring(r.bonusItem),
						tostring(r.bonusTier), (label:gsub('\n', ' ')))
				end
			end
			result(name .. '_bonuses', #bad == 0, #bad == 0 and 'bonuses 0 to 8: titles, pictures, tiers and texts as the server meant them' or table.concat(bad, ' | '))
			modules.game_forge.forgeResultData({ actionType = 1, convergence = true, success = true, leftItemId = 28720, leftTier = 6,
				rightItemId = 34097, rightTier = 6, bonus = 0, coreCount = 0 })
			mem.transferTitle = c.result.title
		end)
		after(name, 5.8, function()
			local r = c.result
			result(name .. '_transfer', mem.transferTitle == 'Convergence Transfer Result' and r.label == 'Your transfer attempt was ' and
				r.labelResult == 'successful.', string.format('"%s": "%s%s"', tostring(mem.transferTitle), tostring(r.label), tostring(r.labelResult)))
			c:closeResult()
		end)
		after(name, 6.6, function()
			if forgeWindow() then
				c:hide()
			end
		end)
	end,
	-- 210: 100 times open and closed: no window parts left behind (C4: each close left its HTML document)
	function()
		local c, name = F(), 'r4_window_memory'
		after(name, 0.2, function()
			if forgeWindow() then
				c:hide()
			end
			c:toggle()
			c:toggle()
			collectgarbage('collect')
			mem.before = { lua = collectgarbage('count'), children = rootWidget:getChildCount() }
		end)
		-- (opened, then closed a moment later as a player's two clicks: closed in the same frame, OTClient's table styles
		-- that wait one frame ran on a destroyed table, Lua errors a player cannot cause)
		for i = 1, 100 do
			after(name, 0.4 + i * 0.1, function()
				c:toggle()
			end)
			after(name, 0.45 + i * 0.1, function()
				c:toggle()
			end)
		end
		after(name, 11.5, function()
			collectgarbage('collect')
			collectgarbage('collect')
			local lua, children = collectgarbage('count'), rootWidget:getChildCount()
			local grown = lua - mem.before.lua
			local events = 0
			for _ in pairs(c.uiEvents or {}) do
				events = events + 1
			end
			-- (the Lua memory of the whole client moves by a megabyte or two either way meanwhile; a window left behind each
			-- time, its bindings with it, would add tens of megabytes)
			result(name, children == mem.before.children and events == 0 and grown < 8192 and not forgeWindow(), string.format(
				'100 times opened and closed: top-level widgets %d then %d, window events left %d, Lua memory %+.0f KB',
				mem.before.children, children, events, grown))
		end)
	end,
	-- 211: the Cyclopedia's misc stats name the legs' and boots' values (C4: they read Dodge and Damage Reflection)
	function()
		local name = 'r4_cyclopedia_labels'
		after(name, 0.3, function()
			local text = g_resources.readFileContents('/modules/game_cyclopedia/tab/character/character.lua') or ''
			local ok = text:find('name = "Transcendence", value = data.dodgeTotal', 1, true) ~= nil and
				text:find('name = "Amplification", value = data.damageReflectionTotal', 1, true) ~= nil
			result(name, ok, ok and 'Transcendence and Amplification name the misc stats' or 'the old labels are still there')
		end)
	end,
	-- 212: the window at 1280 x 800, 1020 x 644 and 2560 x 1400: every tab, the notice away from a forge and the result
	-- window; then each tab's description box with every text it can show (client chat 3, 2026-10-07)
	function()
		local c, name = F(), 'r4_layout'
		freshWindow()
		local t = 0.3
		local function step(fn)
			after(name, t, fn)
			t = t + 0.6
		end
		step(function()
			mem.window = { maximized = g_window.isMaximized(), size = g_window.getSize() }
		end)
		local switchTo = {
			fusion = function() c:toggleFusionMenu() end,
			transfer = function() c:toggleTransferMenu() end,
			conversion = function() c:toggleConversionMenu() end,
		}
		for _, size in ipairs({ { 'size_1280', 1280, 800 }, { 'size_1020', 1020, 644 }, { 'size_2560', 2560, 1400 } }) do
			local set = size[1]
			step(function()
				g_window.resize({ width = size[2], height = size[3] })
			end)
			-- (the window built anew at that size, a moment after the resize: built in the resize's own frame, OTClient laid
			-- the fusion panel out for the old size, which a player never meets)
			step(function()
				if forgeWindow() then
					c:hide()
				end
				if c.rawOpenForgeData then
					modules.game_forge.onOpenForge(c.rawOpenForgeData)
				end
			end)
			step(function()
				c:toggleFusionMenu()
				local first = c.fusion.currentList and c.fusion.currentList[1]
				if first then
					c.fusion.handleSelect(first)
				end
			end)
			step(function()
				checkLayout(set, set .. '_fusion', forgePanel('.forge-window'))
				checkCip(set, 'fusion', forgePanel('.forge-window'))
				c:toggleTransferMenu()
				local donor = c.transfer.currentList.donors and c.transfer.currentList.donors[1]
				if donor then
					c.transfer.handleSelect(donor)
				end
			end)
			step(function()
				checkLayout(set, set .. '_transfer', forgePanel('.forge-window'))
				checkCip(set, 'transfer', forgePanel('.forge-window'))
				c:toggleConversionMenu()
			end)
			step(function()
				checkLayout(set, set .. '_conversion', forgePanel('.forge-window'))
				checkCip(set, 'conversion', forgePanel('.forge-window'))
				c:toggleHistoryMenu()
			end)
			step(function()
				checkLayout(set, set .. '_history', forgePanel('.forge-window'))
				checkCip(set, 'history', forgePanel('.forge-window'))
				c.remote = true -- (the notice as away from a forge)
				c:toggleFusionMenu()
			end)
			step(function()
				checkLayout(set, set .. '_remote', forgePanel('.forge-window'))
				c:updateRemote()
				modules.game_forge.forgeResultData({ actionType = 0, convergence = false, success = true, leftItemId = 34092, leftTier = 0,
					rightItemId = 34092, rightTier = 1, bonus = 4, coreCount = 0 })
			end)
			step(function()
				checkLayout(set, set .. '_result', forgePanel('.result-window'))
				c.callbacks.showBonusCallback()
			end)
			step(function()
				checkLayout(set, set .. '_bonus', forgePanel('.result-window'))
				c:closeResult()
			end)
			-- each tab's description box with every text it can show, set one at a time and measured a moment later (the
			-- words reach the box through the window's bindings, checked every 50 ms, and OTClient's next layout)
			step(function()
				if forgeWindow() then
					c:hide()
				end
				if c.rawOpenForgeData then
					modules.game_forge.onOpenForge(c.rawOpenForgeData)
				end
			end)
			for _, tab in ipairs({ 'fusion', 'transfer', 'conversion' }) do
				step(switchTo[tab])
				for _, text in ipairs(descriptionTexts(c, tab)) do
					after(name, t, function()
						c.description = text
					end)
					after(name, t + 0.25, function()
						checkDescription(set, tab, text)
					end)
					t = t + 0.3
				end
			end
		end
		step(function()
			if forgeWindow() then
				c:hide()
			end
			if mem.window and mem.window.maximized then
				g_window.maximize()
			elseif mem.window then
				g_window.resize(mem.window.size)
			end
			for _, set in ipairs({ 'size_1280', 'size_1020', 'size_2560' }) do
				local L = layoutSets[set] or { issues = { 'not checked' }, texts = 0, pictures = 0 }
				local problems, known = {}, 0
				for _, issue in ipairs(L.issues) do
					if knownFusionRowIssue(issue) then
						known = known + 1
					else
						problems[#problems + 1] = issue
					end
				end
				-- (seven pictures a size: four tabs, the notice away from a forge, the result and its bonus)
				result(name .. '_' .. set, #problems == 0 and L.pictures == 7, string.format('%d pictures, %d texts checked (screen %s)%s%s', L.pictures,
					L.texts, L.screen and (L.screen.width .. 'x' .. L.screen.height) or '?', #problems > 0 and ('; ' .. table.concat(problems, '; ')) or '',
					known > 0 and string.format('; known: %d texts over each other in the fusion rows (the tracker\'s finding on the fusion rows laid out before their styles)', known) or ''))
				-- (chat D, D2: CipSoft's places, every tab)
				local C = cipSets[set] or { issues = { 'not checked' }, parts = 0, tabs = 0 }
				result(name .. '_' .. set .. '_cipsoft', #C.issues == 0 and C.parts > 0, string.format('%d parts at CipSoft\'s places%s%s',
					C.parts, C.tabs == 0 and ' (no CipSoft tab icons in this build: the tabs not measured)' or '',
					#C.issues > 0 and ('; ' .. table.concat(C.issues, '; ', 1, math.min(#C.issues, 8))) or ''))
				local D = descriptionSets[set] or { issues = { 'not checked' }, texts = 0, past = 0, tabs = {} }
				local shown = {}
				for i = 1, math.min(4, #D.issues) do
					shown[i] = D.issues[i]
				end
				-- (every tab measured: a tab whose texts never showed must not pass as "nothing too big")
				local counts, everyTab = {}, true
				for _, tab in ipairs({ 'fusion', 'transfer', 'conversion' }) do
					counts[#counts + 1] = tab .. ' ' .. (D.tabs[tab] or 0)
					everyTab = everyTab and (D.tabs[tab] or 0) > 0
				end
				result('r4_descriptions_' .. set, #D.issues == 0 and everyTab, string.format(
					'%d texts shown in the description boxes (%s), %d past the inside of their box%s', D.texts, table.concat(counts, ', '),
					D.past, #D.issues > 0 and string.format('; %d problems: %s', #D.issues, table.concat(shown, '; ')) or ''))
			end
		end)
	end,
}

local function onGo(n)
	scheduleEvent(function()
		local ok, err
		if n > 200 then
			ok, err = pcall(round4Cases[n - 200] or function() end, now())
		elseif n > 100 then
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
		-- (this run's rows, or the 20 the runner put in, a day ago a minute apart)
		if seconds and (math.abs(seconds - nowSeconds) <= 900 or math.abs(seconds - (nowSeconds - 86400)) <= 2400) then
			dated = dated + 1
		else
			badDates[#badDates + 1] = tostring(row.createdAt)
		end
	end
	result('r2_history_dates', #list > 0 and dated == #list, string.format('%d rows, %d dated this run or a day ago (the runner\'s)%s',
		#list, dated, #badDates > 0 and ('; not: ' .. table.concat(badDates, ', ')) or ''))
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
	-- round 3 runs on the server's "go 101".."go 108" from T+140, 6 s apart; round 4 on "go 201".."go 212" from T+200
	-- (the server's round 4 lasts 149 s, the sum of its cases' lengths in deploy/tests/p4_forge_suite.lua: change both
	-- together. It was 107 s until r4_layout got 66 s, client chat 3, 2026-10-07: the runner closes the client at DONE)
	finish(200 + 149 + 2)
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
	-- LunarisOT's character list (client_lunaris_screen): the character chosen as a click on its row would, then Enter
	local screen = _G.LunarisScreen
	if screen and screen.showing and screen.showing('chars') then
		if not screen.choose(cfg.character) then
			log('FAIL character list: ' .. cfg.character .. ' not in it')
			return
		end
		scheduleEvent(function()
			screen.find('chars', 'enterButton').onClick()
		end, 2000)
		return
	end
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

-- LunarisOT's login screen (client_lunaris_screen): once it shows, the e-mail and the password typed into its Sign In
-- card, then its Sign In button (a client without it: the old login window's fields)
local function signIn(tries)
	local screen = _G.LunarisScreen
	if screen and screen.showing then
		if not screen.showing('login') then
			if tries > 60 then
				log('FAIL login screen: never shown')
				return
			end
			scheduleEvent(function()
				signIn(tries + 1)
			end, 500)
			return
		end
		-- (the runner stops the client by force, which leaves a session mark: the next start asked "did not close
		-- normally: send a report?" over the sign-in, and over the window this suite clicks. forge-run.ps1 clears the
		-- marks since client chat 3, 2026-10-07)
		local question = _G.LunarisReports and LunarisReports.question and LunarisReports.question()
		local asked = question ~= nil and not question:isDestroyed()
		result('start_no_report_question', not asked, asked and 'the report question shows at the start' or 'no report question at the start')
		screen.find('login', 'emailField'):setText(cfg.email)
		screen.find('login', 'passwordField'):setText(cfg.password)
		screen.find('login', 'loginButton').onClick()
	else
		rootWidget:recursiveGetChildById('accountNameTextEdit'):setText(cfg.email)
		rootWidget:recursiveGetChildById('accountPasswordTextEdit'):setText(cfg.password)
		_G.EnterGame.doLogin()
	end
	pickCharacter(0)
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
		signIn(0)
	end, 9000)
end

function LunarisForgeSuite.terminate()
	disconnect(g_game, { onGameStart = onGameStart })
end
