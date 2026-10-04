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
	finish(round1())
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
			end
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
