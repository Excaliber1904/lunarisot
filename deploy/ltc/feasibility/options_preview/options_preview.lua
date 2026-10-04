-- Lunaris Client options preview and checks (test only: build-ltc.ps1 -TestMods, never shipped; client launch chat,
-- 2026-10-04; owner D70, D71; deploy/ltc/fixes/options-lunaris.diff). At the login screen, no login:
-- 1. every Options page at 1280 x 800 and 1020 x 644: "[PREVIEW] shot <size> <page>" for launch-preview.ps1 -Mod
--    lunaris_options_preview, every visible widget's place ("[PREVIEW] geo ...") and each problem: a text past its box,
--    a slider's words under its slider, a box's words under its (i), a part outside its parent or the window;
-- 2. the new behaviour: the first values, a box ticked and kept, Reset Page, Reset All Options (asks; keeps the hotkey
--    preset), the (i) card, the Screenshots page at the login screen, the Help page's links, This Device, the Action
--    Bars' Clear asking first, Repair Files answering, the Recordings card for this graphics card, Exiva out of the game.
-- A failed check is a "problem ... checks ..." line; a passed one "check PASS ...". The settings are this test build's
-- own (its -SettingsName), never a player's.
OptionsPreview = {}

local function log(text)
	g_logger.warning('[PREVIEW] ' .. text)
end

local SIZES = {
	{ name = '1280x800', w = 1280, h = 800 },
	{ name = '1020x644', w = 1020, h = 644 },
}

local function O()
	return modules.client_options
end

local function window()
	return rootWidget:recursiveGetChildById('optionsWindow')
end

local function check(ok, name, detail)
	if ok then
		log('check PASS ' .. name .. (detail and (': ' .. detail) or ''))
	else
		log('problem checks ' .. name .. (detail and (': ' .. detail) or ''))
	end
end

-- the message boxes on the screen, and a button of one by its words
local function messageBoxes()
	local list = {}
	for _, w in ipairs(rootWidget:getChildren()) do
		if w:isVisible() and w:getChildById('holder') and w:getChildById('content') then
			list[#list + 1] = w
		end
	end
	return list
end

-- (a click as the client makes one: connect() may have put a list of handlers on the field)
local function click(widget)
	if widget and widget.onClick then
		signalcall(widget.onClick, widget)
		return true
	end
	return false
end

local function press(box, text)
	local holder = box:getChildById('holder')
	for _, b in ipairs(holder and holder:getChildren() or {}) do
		if b.getText and b:getText() == text then
			return click(b)
		end
	end
	for _, b in ipairs(box:getChildren()) do
		if b.getText and b:getText() == text then
			return click(b)
		end
	end
	return false
end

local function closeBoxes()
	for _, box in ipairs(messageBoxes()) do
		box:destroy()
	end
end

-- the pages, as the tab bar lists them: { name, button }
local function pages()
	local list = {}
	local bar = window():recursiveGetChildById('optionsTabBar')
	for i = 1, bar:getChildCount() do
		local category = bar:getChildByIndex(i)
		local title = category.Button.Title:getText()
		list[#list + 1] = { name = title, button = category.Button }
		for subId in ipairs(category.subCategories or {}) do
			local sub = category:getChildById(subId)
			if sub then
				list[#list + 1] = { name = title .. ' ' .. sub.Button.Title:getText(), button = sub.Button, parent = category.Button }
			end
		end
	end
	return list
end

local function slug(text)
	return (text:lower():gsub('[^%w]+', '-'):gsub('^%-', ''):gsub('%-$', ''))
end

-- OTClient's own pages, which D70 keeps as they are: what they show is noted, not counted (their pictures are looked at)
local OWN_PAGES = { ['controls-general-hotkeys'] = true, ['interface-console'] = true, ['interface-control-buttons'] = true,
	['interface-hp-mp-circle'] = true, ['graphics-effects'] = true, ['sound'] = true }

local function dump(size, sc)
	local W, H = rootWidget:getWidth(), rootWidget:getHeight()
	log(string.format('window %s %s %dx%d', size, sc, W, H))
	local root = window()
	if not root or not root:isVisible() then
		log('problem ' .. size .. ' ' .. sc .. ' the Options window is not showing')
		return
	end
	local function log(text)
		if OWN_PAGES[sc] and text:find('^problem ') then
			text = 'note' .. text:sub(8)
		end
		g_logger.warning('[PREVIEW] ' .. text)
	end
	-- (inScroll: inside a scroll area, whose content may run past it all the way down; inOwn: inside OTClient's own
	-- page list on the left or a scroll bar, whose parts are drawn past their frames by design)
	local function walk(widget, path, inScroll, inOwn)
		for i, c in ipairs(widget:getChildren()) do
			if c:isVisible() and c:getWidth() > 0 and c:getHeight() > 0 then
				local id = c:getId()
				if id == '' or id:find('^widget') then
					id = path .. '#' .. i
				end
				local r = c:getRect()
				local text = c.getText and c:getText() or ''
				log(string.format('geo %s %s %s %d %d %d %d %s', size, sc, id, r.x, r.y, r.width, r.height, (text:gsub('\n', ' | '))))
				if text ~= '' and c.getTextSize and c:getClassName() ~= 'UITextEdit' then
					local ts = c:getTextSize()
					if ts.width > r.width + 1 or ts.height > r.height + 1 then
						log(string.format('problem %s %s %s text %dx%d in %dx%d', size, sc, id, ts.width, ts.height, r.width, r.height))
					end
					-- a slider's words clear of its slider; a box's words clear of its (i)
					local bar = c:getChildById('valueBar')
					if bar and bar:isVisible() and r.x + 18 + ts.width > bar:getX() - 4 then
						log(string.format('problem %s %s %s text reaches its slider', size, sc, id))
					end
					local info = c:getChildById('toolTipWidget')
					if info and info:isVisible() and c:getClassName() == 'UICheckBox' and r.x + 20 + ts.width > info:getX() - 4 then
						log(string.format('problem %s %s %s text reaches its (i)', size, sc, id))
					end
				end
				local own = inOwn or c:getClassName():find('ScrollBar', 1, true) ~= nil or c:getId() == 'optionsTabBar'
				if widget ~= root and not inScroll and not own then
					local pr = widget:getRect()
					if r.x < pr.x or r.y < pr.y or r.x + r.width > pr.x + pr.width or r.y + r.height > pr.y + pr.height then
						log(string.format('problem %s %s %s outside its parent %s', size, sc, id, path))
					end
				end
				if not inScroll and (r.x < 0 or r.y < 0 or r.x + r.width > W or r.y + r.height > H) then
					log(string.format('problem %s %s %s outside the window', size, sc, id))
				end
				walk(c, id, inScroll or c:getClassName() == 'UIScrollArea', own)
			end
		end
	end
	walk(root, 'options', false, false)
end

-- 2. the checks (once, at the first size)
local function checks(done)
	local o = O()
	local steps = {}
	local function add(fn)
		steps[#steps + 1] = fn
	end
	local function find(id)
		return window():recursiveGetChildById(id)
	end
	local function open(name)
		for _, page in ipairs(pages()) do
			if page.name == name then
				if page.parent then
					page.parent:onClick()
				end
				page.button:onClick()
				return true
			end
		end
		return false
	end

	-- a clean start: Reset All Options asks, then every option is as it came; the hotkey preset stays
	add(function(nextStep)
		local preset = o.getOption('listKeybindsPanel')
		o.setOption('walkTurnDelay', 300)
		o.setOption('askBeforeStowing', false)
		o.setOption('showPing', true)
		o.askResetAll()
		scheduleEvent(function()
			local boxes = messageBoxes()
			check(#boxes == 1, 'reset_all_asks', #boxes .. ' box(es)')
			local pressed = boxes[1] and press(boxes[1], tr('Reset'))
			scheduleEvent(function()
				check(pressed and o.getOption('walkTurnDelay') == 100 and o.getOption('askBeforeStowing') == true and o.getOption('showPing') == false,
					'reset_all', string.format('walk delay %s, ask before stowing %s, ping %s', tostring(o.getOption('walkTurnDelay')), tostring(o.getOption('askBeforeStowing')), tostring(o.getOption('showPing'))))
				check(o.getOption('listKeybindsPanel') == preset, 'reset_all_keeps_hotkeys', tostring(preset))
				nextStep()
			end, 300)
		end, 300)
	end)
	-- the new options' first values
	add(function(nextStep)
		local wrong = {}
		for _, key in ipairs({ 'alwaysTurnOnWall', 'askBeforeBuying', 'askBeforeStowing', 'stayLoggedIn', 'quickLootNearby', 'autoChaseOverride' }) do
			if o.getOption(key) ~= true then
				wrong[#wrong + 1] = key
			end
		end
		check(#wrong == 0, 'first_values', #wrong == 0 and 'all on' or table.concat(wrong, ', '))
		nextStep()
	end)
	-- a box unticked is kept; Reset Page brings the page back
	add(function(nextStep)
		open('Misc.')
		local box = find('askBeforeBuying')
		box:setChecked(false)
		check(o.getOption('askBeforeBuying') == false and g_settings.getBoolean('askBeforeBuying') == false, 'untick_kept')
		click(find('resetPageButton'))
		check(o.getOption('askBeforeBuying') == true and box:isChecked(), 'reset_page')
		nextStep()
	end)
	-- the (i): a card with the words on a click, gone on the next
	add(function(nextStep)
		open('Controls')
		local row = find('alwaysTurnOnWall')
		local icon = row and row:getChildById('toolTipWidget')
		if icon then
			click(icon)
		end
		scheduleEvent(function()
			local card
			for _, w in ipairs(rootWidget:getChildren()) do
				if w:getStyleName() == 'OptionInfoCard' then
					card = w
				end
			end
			local text = card and card:getChildById('text'):getText() or ''
			local r = card and card:getRect()
			check(card ~= nil and text:find('wall', 1, true) ~= nil and r.x >= 0 and r.y >= 0 and r.x + r.width <= rootWidget:getWidth() and r.y + r.height <= rootWidget:getHeight(),
				'info_card', text:gsub('\n', ' '))
			log('shot ' .. 'checks' .. ' info-card')
			scheduleEvent(function()
				if icon then
					click(icon)
				end
				scheduleEvent(function()
					local still = false
					for _, w in ipairs(rootWidget:getChildren()) do
						if w:getStyleName() == 'OptionInfoCard' then
							still = true
						end
					end
					check(not still, 'info_card_closes')
					nextStep()
				end, 200)
			end, 1500)
		end, 300)
	end)
	-- Screenshots at the login screen, before Recordings and Help
	add(function(nextStep)
		local names = {}
		for _, page in ipairs(pages()) do
			if page.name:find('^Misc%. ') then
				names[#names + 1] = page.name:sub(7)
			end
		end
		check(table.concat(names, ', ') == 'Gameplay, Screenshots, Recordings, Help', 'misc_pages', table.concat(names, ', '))
		local panel = modules.game_notifications.getOptionPanel()
		check(panel ~= nil and panel.allCheckBox:getChildCount() == 7, 'screenshot_events', panel and (panel.allCheckBox:getChildCount() .. ' moments') or 'no page')
		nextStep()
	end)
	-- Help's links
	add(function(nextStep)
		local opened = {}
		local real = g_platform.openUrl
		g_platform.openUrl = function(url) opened[#opened + 1] = url return true end
		open('Misc. Help')
		for _, id in ipairs({ 'guidesButton', 'supportButton', 'websiteButton' }) do
			local b = find(id)
			click(b)
		end
		g_platform.openUrl = real
		local want = { Services.guides, Services.website .. '/support', Services.website }
		check(opened[1] == want[1] and opened[2] == want[2] and opened[3] == want[3], 'help_links', table.concat(opened, ' '))
		nextStep()
	end)
	-- This Device as it is
	add(function(nextStep)
		open('Misc.')
		local remembered = EnterGame.hasRememberedDevice()
		local text = find('deviceText'):getText()
		check((remembered and text:find('on', 1, true) ~= nil or not remembered and text:find('off', 1, true) ~= nil) and find('forgetDeviceButton'):isEnabled() == remembered,
			'this_device', text)
		nextStep()
	end)
	-- Clear asks first (No: nothing happens)
	add(function(nextStep)
		open('Interface Action Bars')
		local b = find('clearBottomBar1')
		click(b)
		scheduleEvent(function()
			local boxes = messageBoxes()
			local box = boxes[1]
			local title = box and box:getChildById('title') and box:getChildById('title'):getText() or ''
			check(box ~= nil and title == tr('Clear Action Bars'), 'clear_asks', box and box:getChildById('content'):getText() or 'no box')
			log('shot checks clear-asks')
			scheduleEvent(function()
				if box then
					press(box, tr('No'))
				end
				scheduleEvent(function()
					check(#messageBoxes() == 0, 'clear_no')
					nextStep()
				end, 200)
			end, 1500)
		end, 300)
	end)
	-- Repair Files answers (a test build may have no signed release: then it says so)
	add(function(nextStep)
		local b = find('repairButton')
		click(b)
		local tries = 0
		local function waitAnswer()
			tries = tries + 1
			local box = messageBoxes()[1]
			local text = box and box:getChildById('content'):getText() or ''
			local final = text ~= '' and not text:find('Checking', 1, true) and not text:find('Fetching', 1, true)
			if not final and tries < 120 then
				scheduleEvent(waitAnswer, 250)
				return
			end
			check(final and not text:find('could not', 1, true), 'repair_answers', text)
			log('shot checks repair')
			scheduleEvent(function()
				closeBoxes()
				nextStep()
			end, 1500)
		end
		scheduleEvent(waitAnswer, 300)
	end)
	-- Recordings: the graphics card's card only for NVIDIA or AMD
	add(function(nextStep)
		open('Misc. Recordings')
		local gpu = ((g_graphics.getVendor() or '') .. ' ' .. (g_graphics.getRenderer() or '')):lower()
		local expected = gpu:find('nvidia', 1, true) ~= nil or gpu:find('amd', 1, true) ~= nil or gpu:find('radeon', 1, true) ~= nil or gpu:find('ati technologies', 1, true) ~= nil
		local card = find('gpuCard')
		check(card:isVisible() == expected, 'recordings_gpu_card', gpu .. ': ' .. find('gpuTitle'):getText())
		nextStep()
	end)
	-- Auto Loot out of the game: the box waits, its note says where it works
	add(function(nextStep)
		open('Misc. Gameplay')
		local box, note = find('autoLootMode'), find('autoLootNote')
		check(box and not box:isEnabled() and note:getText() == tr('In the game'), 'auto_loot_offline', note and note:getText() or 'no row')
		nextStep()
	end)
	-- Exiva out of the game: it says to open it in the game
	add(function(nextStep)
		open('Misc. Gameplay')
		local b = find('exivaButton')
		click(b)
		scheduleEvent(function()
			local box = messageBoxes()[1]
			check(box ~= nil and box:getChildById('content'):getText():find('in the game', 1, true) ~= nil, 'exiva_offline', box and box:getChildById('content'):getText() or 'no box')
			closeBoxes()
			nextStep()
		end, 300)
	end)
	local i = 0
	local function nextStep()
		i = i + 1
		if steps[i] then
			steps[i](nextStep)
		else
			done()
		end
	end
	nextStep()
end

-- 1. every page at a size (opened as the player opens it: toggle also fills General Hotkeys)
local function pagesAt(size, done)
	if not window():isVisible() then
		O().toggle()
	end
	local list = pages()
	local i = 0
	local function nextPage()
		i = i + 1
		local page = list[i]
		if not page then
			done()
			return
		end
		if page.parent then
			page.parent:onClick()
		end
		page.button:onClick()
		scheduleEvent(function()
			local name = slug(page.name)
			dump(size.name, name)
			log('shot ' .. size.name .. ' ' .. name)
			scheduleEvent(nextPage, 1200)
		end, 400)
	end
	nextPage()
end

local sizeIndex = 0
local function nextSize()
	sizeIndex = sizeIndex + 1
	local size = SIZES[sizeIndex]
	if not size then
		O().hide()
		log('DONE')
		scheduleEvent(function() g_app.exit() end, 500)
		return
	end
	local function go()
		scheduleEvent(function()
			pagesAt(size, function()
				if sizeIndex == 1 then
					checks(nextSize)
				else
					nextSize()
				end
			end)
		end, 1500)
	end
	local function resize()
		g_window.move({ x = 40, y = 40 })
		g_window.resize({ width = size.w, height = size.h })
		go()
	end
	if g_window.isMaximized() then
		log('restore')
		scheduleEvent(resize, 1500)
	else
		resize()
	end
end

-- after the launch screen is gone (the login screen shows)
local function waitForScreen(tries)
	local screen = rootWidget:getChildById('lunarisScreen')
	if (not screen or not screen:isVisible() or rootWidget:getChildById('launchOverlay')) and tries < 300 then
		scheduleEvent(function() waitForScreen(tries + 1) end, 100)
		return
	end
	log('start')
	scheduleEvent(nextSize, 3000)
end

function OptionsPreview.init()
	scheduleEvent(function() waitForScreen(0) end, 500)
end
