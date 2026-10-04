-- Options prototype for the owner's decision (test only, never shipped; client launch chat, 2026-10-04). It rebuilds the
-- pages that change in OTClient's own Options window with the window's own widgets, so the pictures show the real look:
-- Controls, Misc., Gameplay, Screenshots, Recordings, Help, the footer and one (i) card. Nothing here is wired to a
-- setting; the real pages are built after the owner's answer. OptionsProto.shoot() pages through them and saves each with
-- the client's own screenshot (optafter_NN.png in the settings folder).
OptionsProto = {}

local opts = modules.client_options
local HELP = '/images/icons/show_gui_help_grey'

-- a page: rows stacked from the top
local function newPage(parent)
	local page = g_ui.createWidget('UIWidget', parent or opts.getPanel())
	page:fill('parent')
	page:hide()
	page.rows = 0
	return page
end

local function addPanel(page, height, gap)
	local panel = g_ui.createWidget('SmallReversedQtPanel', page)
	page.rows = page.rows + 1
	panel:setId('row' .. page.rows)
	panel:addAnchor(AnchorLeft, 'parent', AnchorLeft)
	panel:addAnchor(AnchorRight, 'parent', AnchorRight)
	if page.rows == 1 then
		panel:addAnchor(AnchorTop, 'parent', AnchorTop)
	else
		panel:addAnchor(AnchorTop, 'row' .. (page.rows - 1), AnchorBottom)
		panel:setMarginTop(gap or 7)
	end
	panel:setHeight(height or 22)
	return panel
end

local function helpIcon(panel)
	local icon = g_ui.createWidget('UIWidget', panel)
	icon:setImageSource(HELP)
	icon:setSize({ width = 12, height = 12 })
	icon:addAnchor(AnchorRight, 'parent', AnchorRight)
	icon:addAnchor(AnchorVerticalCenter, 'parent', AnchorVerticalCenter)
	icon:setMarginRight(3)
	return icon
end

local function check(page, text, on, enabled)
	local panel = addPanel(page)
	local box = g_ui.createWidget('OptionCheckBoxMarked', panel)
	box.onCheckChange = function() end
	box:setText(text)
	box:setChecked(on)
	if enabled == false then
		box:setEnabled(false)
		box:setColor('#808080')
	end
	return box
end

local function combo(page, label, choices, current)
	local panel = addPanel(page, 32)
	local l = g_ui.createWidget('Label', panel)
	l:setText(label)
	l:setColor('#c0c0c0')
	l:addAnchor(AnchorLeft, 'parent', AnchorLeft)
	l:addAnchor(AnchorVerticalCenter, 'parent', AnchorVerticalCenter)
	l:setMarginLeft(18)
	l:setTextAutoResize(true)
	local c = g_ui.createWidget('QtComboBox', panel)
	for _, choice in ipairs(choices) do
		c:addOption(choice)
	end
	c:setCurrentOption(current)
	c:setWidth(170)
	c:addAnchor(AnchorLeft, 'prev', AnchorRight)
	c:addAnchor(AnchorVerticalCenter, 'parent', AnchorVerticalCenter)
	c:setMarginLeft(10)
	helpIcon(panel)
	return c
end

local function slider(page, text, value)
	local panel = addPanel(page)
	local s = g_ui.createWidget('OptionScaleScroll', panel)
	s:setText(text)
	s:fill('parent')
	s.valueBar.onValueChange = function() end
	s.valueBar:setRange(10, 500)
	s.valueBar:setValue(value)
	return s
end

local function buttons(page, list, height)
	local panel = addPanel(page, height or 32)
	local prev
	for _, text in ipairs(list) do
		local b = g_ui.createWidget('QtButton', panel)
		b:setText(text)
		b:setSize({ width = math.max(120, #text * 7 + 20), height = 20 })
		b:addAnchor(AnchorVerticalCenter, 'parent', AnchorVerticalCenter)
		if prev then
			b:addAnchor(AnchorLeft, 'prev', AnchorRight)
			b:setMarginLeft(10)
		else
			b:addAnchor(AnchorLeft, 'parent', AnchorLeft)
			b:setMarginLeft(10)
		end
		prev = b
	end
	return panel
end

local function heading(page, text)
	local panel = addPanel(page, 20, 12)
	panel:setImageSource('')
	local l = g_ui.createWidget('Label', panel)
	l:setText(text)
	l:setFont('verdana-11px-rounded')
	l:setColor('#e8d9a8')
	l:addAnchor(AnchorLeft, 'parent', AnchorLeft)
	l:addAnchor(AnchorVerticalCenter, 'parent', AnchorVerticalCenter)
	l:setMarginLeft(4)
	l:setTextAutoResize(true)
	return panel
end

-- a box of plain lines (pre-wrapped: OTClient's word wrap can cut the last word)
local function card(page, title, lines, buttonText)
	local height = 30 + #lines * 16 + (buttonText and 32 or 6)
	local panel = addPanel(page, height, 10)
	local t = g_ui.createWidget('Label', panel)
	t:setText(title)
	t:setFont('verdana-11px-rounded')
	t:setColor('#e8d9a8')
	t:addAnchor(AnchorLeft, 'parent', AnchorLeft)
	t:addAnchor(AnchorTop, 'parent', AnchorTop)
	t:setMarginLeft(10)
	t:setMarginTop(6)
	t:setTextAutoResize(true)
	local body = g_ui.createWidget('Label', panel)
	body:setText(table.concat(lines, '\n'))
	body:setColor('#c0c0c0')
	body:addAnchor(AnchorLeft, 'parent', AnchorLeft)
	body:addAnchor(AnchorTop, 'prev', AnchorBottom)
	body:setMarginLeft(10)
	body:setMarginTop(4)
	body:setTextAutoResize(true)
	if buttonText then
		local b = g_ui.createWidget('QtButton', panel)
		b:setText(buttonText)
		b:setSize({ width = #buttonText * 7 + 24, height = 20 })
		b:addAnchor(AnchorLeft, 'parent', AnchorLeft)
		b:addAnchor(AnchorBottom, 'parent', AnchorBottom)
		b:setMarginLeft(10)
		b:setMarginBottom(6)
	end
	return panel
end

local function findPage(test)
	for _, child in ipairs(opts.getPanel():getChildren()) do
		if test(child) then
			return child
		end
	end
end

local function clear(page)
	for _, child in ipairs(page:getChildren()) do
		child:hide()
	end
	page.rows = 0
end

local pages = {}

local function buildControls()
	local page = findPage(function(p) return p:getChildById('generalScrollArea') ~= nil end)
	if not page then
		return
	end
	-- a fresh page on top of the old one's place (the old rows hidden)
	clear(page)
	local inner = newPage(page)
	inner:show()
	combo(inner, 'Mouse Preset:', { 'Regular Controls', 'Classic Controls', 'Left Smart-Click' }, 'Regular Controls')
	combo(inner, 'Loot Click (Classic Controls):', { 'Right', 'Shift+Right', 'Left' }, 'Right')
	check(inner, 'Smart Walking (two arrow keys walk diagonally)', false)
	check(inner, 'Always Turn When Walking Into a Wall', true)
	check(inner, 'Drag Whole Stacks Without Ctrl', false)
	check(inner, 'Enter Turns Chat Off', false)
	check(inner, 'Open Containers Maximized', false)
	check(inner, 'Show Text Messages on the Game Screen', true)
	heading(inner, 'Advanced')
	slider(inner, 'Walk Delay After Turning: 100 ms', 100)
	slider(inner, 'Walk Delay After a Teleport: 50 ms', 50)
	slider(inner, 'Walk Delay After a Floor Change: 50 ms', 50)
	pages.controls = page
end

local function buildMisc()
	local page = newPage()
	check(page, 'Ask Before Buying Products', true)
	check(page, 'Ask Before Stowing Container Content', true)
	check(page, 'Stay Logged In for Session', true)
	heading(page, 'This Device')
	card(page, 'Remember Me on This Device: On', {
		'Set on the login screen. This PC keeps a sign-in key for 30 days',
		'(never your password). Forget it here, or log out everywhere',
		'from Account Management on the website.' }, 'Forget This Device')
	heading(page, 'More')
	buttons(page, { 'Helper Settings...', 'Reset All Options...' })
	pages.misc = page
	return page
end

local function buildGameplay()
	local page = newPage()
	check(page, 'Auto Chase Off', true)
	check(page, 'Quick Loot Nearby Corpses', true)
	combo(page, 'Auto Loot:', { 'Off', 'Monsters', 'Monsters and Bosses' }, 'Off')
	buttons(page, { 'Who Can Find Me With Exiva...' })
	check(page, 'Allow All to Inspect Me (comes with the server update)', false, false)
	pages.gameplay = page
	return page
end

local function buildScreenshots()
	local page = newPage()
	check(page, 'Take Screenshots Automatically', false)
	check(page, 'Only Capture the Game Window', true)
	heading(page, 'Take a Screenshot When')
	for _, event in ipairs({ 'You Level Up', 'A Skill Goes Up', 'You Gain an Achievement', 'You Defeat a Boss', 'Your Character Dies' }) do
		check(page, event, true)
	end
	buttons(page, { 'Open the Screenshots Folder' })
	card(page, 'A Screenshot Now', { 'Your screenshot key is set in Controls > General Hotkeys.', 'Screenshots stay on your PC. Nothing is uploaded.' })
	pages.screenshots = page
	return page
end

local function buildRecordings()
	local page = newPage()
	card(page, 'Record Your Best Moments With Windows (Built In)', {
		'1. Press Win+G and turn on "Record what happened"',
		'   (Settings > Gaming > Captures).',
		'2. In the game, press Win+Alt+G to save the last 30 seconds',
		'   (up to 10 minutes). Clips go to Videos\\Captures.' }, 'Open Capture Settings')
	card(page, 'NVIDIA or AMD Graphics', {
		'NVIDIA App: Instant Replay, save with Alt+Shift+F10.',
		'AMD Software: Instant Replay, save with Ctrl+Shift+S.' })
	card(page, 'OBS Studio (Free)', {
		'Its Replay Buffer saves the last minutes on a key you choose.' })
	card(page, 'Your Clips Stay Yours', { 'Recordings stay on your PC. The Lunaris Client never uploads them.' })
	pages.recordings = page
	return page
end

local function buildHelp(helpPage)
	clear(helpPage)
	local inner = newPage(helpPage)
	inner:show()
	buttons(inner, { "What's New", 'Guides on the Website' })
	buttons(inner, { 'Server Info', 'Support' })
	card(inner, 'Language', { 'English. More languages may come once the game and', 'our windows are translated together.' })
	pages.help = helpPage
end

-- the footer: the version, Repair Files, Reset Page and Ok
local function buildFooter(window)
	local version = g_ui.createWidget('Label', window)
	version:setText('Version: ' .. tostring(LUNARIS_BUILD))
	version:setColor('#c0c0c0')
	version:addAnchor(AnchorLeft, 'parent', AnchorLeft)
	version:addAnchor(AnchorBottom, 'parent', AnchorBottom)
	version:setMarginBottom(-5)
	version:setTextAutoResize(true)
	local repair = g_ui.createWidget('QtButton', window)
	repair:setText('Repair Files')
	repair:setSize({ width = 90, height = 20 })
	repair:addAnchor(AnchorLeft, 'prev', AnchorRight)
	repair:addAnchor(AnchorVerticalCenter, 'prev', AnchorVerticalCenter)
	repair:setMarginLeft(10)
	local reset = g_ui.createWidget('QtButton', window)
	reset:setText('Reset Page')
	reset:setSize({ width = 80, height = 20 })
	reset:addAnchor(AnchorRight, 'parent', AnchorRight)
	reset:addAnchor(AnchorBottom, 'parent', AnchorBottom)
	reset:setMarginRight(74)
	reset:setMarginBottom(-8)
end

-- one (i) card, as every (i) opens (tap or click; hover on a PC)
function OptionsProto.showCard()
	local window = opts.getPanel():getParent()
	local c = g_ui.createWidget('UIWidget', window)
	c:setId('protoCard')
	c:setImageSource('/images/ui/window_new')
	c:setImageBorder(4)
	c:setImageBorderTop(16)
	c:setSize({ width = 330, height = 146 })
	c:addAnchor(AnchorTop, 'parent', AnchorTop)
	c:addAnchor(AnchorRight, 'parent', AnchorRight)
	c:setMarginTop(66)
	c:setMarginRight(16)
	local t = g_ui.createWidget('Label', c)
	t:setText('Quick Loot Nearby Corpses')
	t:setColor('#dcdcdc')
	t:addAnchor(AnchorTop, 'parent', AnchorTop)
	t:addAnchor(AnchorHorizontalCenter, 'parent', AnchorHorizontalCenter)
	t:setMarginTop(2)
	t:setTextAutoResize(true)
	local body = g_ui.createWidget('Label', c)
	body:setText(table.concat({
		'On: one quick loot takes the loot of every corpse',
		'on your square and the 8 around you (up to 30).',
		'Off: only the corpse you click.',
		'',
		'The server checks your loot rights, as always.' }, '\n'))
	body:setColor('#c0c0c0')
	body:addAnchor(AnchorLeft, 'parent', AnchorLeft)
	body:addAnchor(AnchorTop, 'parent', AnchorTop)
	body:setMarginLeft(12)
	body:setMarginTop(28)
	body:setTextAutoResize(true)
	local close = g_ui.createWidget('QtButton', c)
	close:setText('Close')
	close:setSize({ width = 60, height = 20 })
	close:addAnchor(AnchorRight, 'parent', AnchorRight)
	close:addAnchor(AnchorBottom, 'parent', AnchorBottom)
	close:setMarginRight(10)
	close:setMarginBottom(8)
	close.onClick = function() c:destroy() end
end

function OptionsProto.build()
	local window = opts.getPanel():getParent()
	local helpPage = findPage(function(p)
		for _, row in ipairs(p:getChildren()) do
			for _, b in ipairs(row:getChildren()) do
				if b.getText and b:getText() == 'Clear Cache' then
					return true
				end
			end
		end
		return false
	end)
	buildControls()
	buildHelp(helpPage)
	local misc = buildMisc()
	local gameplay = buildGameplay()
	local shots = buildScreenshots()
	local rec = buildRecordings()
	-- Recordings before Misc. (as RubinOT), Misc.'s pages: Gameplay, Screenshots, Help
	opts.removeCategory('Misc.')
	opts.createCategory('Recordings', '/images/icons/icon_streamers', rec)
	opts.createCategory('Misc.', '/images/icons/icon_misc', misc)
	opts.addButton('Misc.', 'Gameplay', gameplay)
	opts.addButton('Misc.', 'Screenshots', shots)
	opts.addButton('Misc.', 'Help', helpPage)
	buildFooter(window)
end

function OptionsProto.shoot()
	-- the first-start language picker hidden, as recommended (D-11; it showed only two labels over the login screen)
	local picker = g_ui.getRootWidget():recursiveGetChildById('localesWindow')
	if picker then
		picker:hide()
	end
	OptionsProto.build()
	local shots = {
		{ 'Controls' }, { 'Misc.' }, { 'Misc.', 'Gameplay' }, { 'Misc.', 'Screenshots' }, { 'Misc.', 'Help' }, { 'Recordings' }, { 'card' },
	}
	for i, s in ipairs(shots) do
		scheduleEvent(function()
			if s[1] == 'card' then
				opts.openOptionsCategory('Misc.', 'Gameplay')
				OptionsProto.showCard()
			else
				opts.openOptionsCategory(s[1], s[2])
			end
			scheduleEvent(function() g_app.doScreenshot(string.format('optafter_%02d.png', i)) end, 600)
		end, i * 1500)
	end
end
