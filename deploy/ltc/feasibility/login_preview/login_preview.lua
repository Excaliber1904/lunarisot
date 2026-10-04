-- Lunaris Client login screen preview (test only: build-ltc.ps1 -TestMods, never shipped; client launch chat, 2026-10-04).
-- Shows the real login screen (modules/client_lunaris_screen) with this PC's website and login server behind it (news,
-- hints, events, boosted, players online) at several window sizes; deploy/ltc/feasibility/launch-preview.ps1 -Mod
-- lunaris_login_preview takes a picture at each "[PREVIEW] shot <size> <scenario>". It logs every visible widget's
-- place ("[PREVIEW] geo ...") and each problem ("[PREVIEW] problem ...": text past its box, a part outside its parent or
-- the window, the old login window or panels showing). Nothing is typed into a real login: the fields are filled for
-- one picture and cleared.
LoginPreview = {}

local function log(text)
	g_logger.warning('[PREVIEW] ' .. text)
end

local SIZES = {
	{ name = 'max' },
	{ name = '1920x1080', w = 1920, h = 1080 },
	{ name = '1366x768', w = 1366, h = 768 },
	{ name = '1280x800', w = 1280, h = 800 },
	{ name = '1020x644', w = 1020, h = 644 },
}

local NOTES = {
	current = 'beta-opens',
	releases = {
		{ id = 'beta-opens', version = '1', date = '2026-11-14', title = 'The Beta Opens', intro = 'Welcome to the LunarisOT beta. Here is what changed in the Lunaris Client.', sections = {
			{ kind = 'added', items = { { text = 'The client updates itself: only changed files download, each one checked.' }, { text = "A What's New screen after every update." } } },
			{ kind = 'changed', items = { { text = "The login screen and the character list in LunarisOT's own look." } } },
		} },
		{ id = 'forge-fixes', version = '0', date = '2026-11-02', title = 'Forge Fixes', intro = 'Two fixes for the Exaltation Forge.', sections = {
			{ kind = 'fixed', items = { { text = 'The client no longer closes when you click an item in the Forge.' } } },
		} },
	},
}

-- made-up characters for the character list (no login: CharacterList.create gets them directly)
local CHARACTERS = {
	{ name = 'Mira Nightveil', level = 187, vocation = 'Master Sorcerer', outfitid = 138, headcolor = 95, torsocolor = 94, legscolor = 94, detailcolor = 95, addonsflags = 3 },
	{ name = 'Sir Aldric', level = 312, vocation = 'Elite Knight', outfitid = 131, headcolor = 78, torsocolor = 94, legscolor = 58, detailcolor = 76, addonsflags = 3 },
	{ name = 'Brother Kael', level = 94, vocation = 'Exalted Monk', outfitid = 128, headcolor = 78, torsocolor = 76, legscolor = 76, detailcolor = 78, addonsflags = 0 },
	{ name = 'Lyra Swiftshot', level = 41, vocation = 'Paladin', outfitid = 137, headcolor = 82, torsocolor = 101, legscolor = 101, detailcolor = 82, addonsflags = 1 },
	{ name = 'Old Thorn', level = 8, vocation = 'Druid', outfitid = 130, headcolor = 82, torsocolor = 101, legscolor = 101, detailcolor = 82, addonsflags = 0 },
	{ name = 'A Hidden One', level = 500, vocation = 'Knight', outfitid = 131, headcolor = 0, torsocolor = 0, legscolor = 0, detailcolor = 0, addonsflags = 0, hidden = true },
	{ name = 'Fennick', level = 23, vocation = 'Sorcerer', outfitid = 130, headcolor = 95, torsocolor = 94, legscolor = 94, detailcolor = 95, addonsflags = 0 },
	{ name = 'Gwyneth Of The Long Name Hills', level = 156, vocation = 'Royal Paladin', outfitid = 137, headcolor = 78, torsocolor = 69, legscolor = 58, detailcolor = 76, addonsflags = 2 },
}
for _, c in ipairs(CHARACTERS) do
	c.worldName, c.worldIp, c.worldPort, c.pvptype = 'LunarisOT', '127.0.0.1', 7172, 1
end

local function screen(sc)
	return rootWidget:getChildById(sc and sc:find('^characters') and 'lunarisCharacters' or 'lunarisScreen')
end

local function dump(size, sc)
	local W, H = rootWidget:getWidth(), rootWidget:getHeight()
	log(string.format('window %s %s %dx%d', size, sc, W, H))
	local root = screen(sc)
	if not root or not root:isVisible() then
		log('problem ' .. size .. ' ' .. sc .. ' the screen is not showing')
		return
	end
	-- the old login window and panels must stay hidden behind ours
	local old = {
		enterGame = rootWidget:getChildById('enterGame'),
		topMenu = rootWidget:getChildById('topMenu'),
		bottomMenu = rootWidget:getChildById('bottomMenu'),
		lunarisLogo = rootWidget:getChildById('lunarisLogo'),
		charactersWindow = rootWidget:getChildById('charactersWindow'),
	}
	for name, widget in pairs(old) do
		if widget and widget.isVisible and widget:isVisible() then
			log(string.format('problem %s %s the old %s is showing', size, sc, name))
		end
	end
	local function walk(widget, path)
		for i, c in ipairs(widget:getChildren()) do
			if c:isVisible() then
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
				end
				if widget ~= root then
					local pr = widget:getRect()
					if r.x < pr.x or r.y < pr.y or r.x + r.width > pr.x + pr.width or r.y + r.height > pr.y + pr.height then
						log(string.format('problem %s %s %s outside its parent %s', size, sc, id, path))
					end
				end
				if r.x < 0 or r.y < 0 or r.x + r.width > W or r.y + r.height > H then
					if not id:find('Shadow$') then
						log(string.format('problem %s %s %s outside the window', size, sc, id))
					end
				end
				walk(c, id)
			end
		end
	end
	walk(root, 'screen')
end

-- the scenarios at each size: the screen as it is, the fields filled (cleared again), What's New over it
local function scenarios(size, done)
	local steps = {
		function(nextStep)
			dump(size.name, 'login')
			log('shot ' .. size.name .. ' login')
			scheduleEvent(nextStep, 1500)
		end,
		function(nextStep)
			local root = screen()
			root:recursiveGetChildById('emailField'):setText('hero@example.com')
			root:recursiveGetChildById('passwordField'):setText('preview-only')
			root:recursiveGetChildById('passwordField'):focus()
			scheduleEvent(function()
				dump(size.name, 'filled')
				log('shot ' .. size.name .. ' filled')
				scheduleEvent(function()
					root:recursiveGetChildById('emailField'):setText('')
					root:recursiveGetChildById('passwordField'):setText('')
					nextStep()
				end, 1500)
			end, 300)
		end,
		function(nextStep)
			local saved = LunarisLaunch.installedNotes
			LunarisLaunch.installedNotes = function() return NOTES end
			local shown = LunarisLaunch.showWhatsNew()
			LunarisLaunch.installedNotes = saved
			scheduleEvent(function()
				log(shown and ('shot ' .. size.name .. ' whatsnew') or ('problem ' .. size.name .. " whatsnew What's New did not open"))
				scheduleEvent(function()
					local overlay = rootWidget:getChildById('launchOverlay')
					local button = overlay and overlay:recursiveGetChildById('continueButton')
					if button then
						button.onClick()
					end
					scheduleEvent(function()
						if rootWidget:getChildById('launchOverlay') then
							log('problem ' .. size.name .. " whatsnew Close left What's New open")
						end
						nextStep()
					end, 300)
				end, 1500)
			end, 500)
		end,
		-- the character list: made-up characters (one hidden), highest level first; then one row down; then Log Out
		function(nextStep)
			CharacterList.create(CHARACTERS, { status = '', premDays = 24, subStatus = SubscriptionStatus.Premium })
			CharacterList.show()
			scheduleEvent(function()
				dump(size.name, 'characters')
				log('shot ' .. size.name .. ' characters')
				scheduleEvent(function()
					local card = rootWidget:recursiveGetChildById('lunarisCharacters')
					local list = card and card:recursiveGetChildById('listCard')
					if list and list.onKeyDown then
						list.onKeyDown(list, KeyDown)
						list.onKeyDown(list, KeyDown)
					end
					scheduleEvent(function()
						dump(size.name, 'characters-down')
						log('shot ' .. size.name .. ' characters-down')
						scheduleEvent(function()
							local logout = card and card:recursiveGetChildById('logoutButton')
							if logout then
								logout.onClick()
							end
							scheduleEvent(function()
								local login = screen('login')
								if not login or not login:isVisible() then
									log('problem ' .. size.name .. ' logout the login screen did not come back')
								end
								if rootWidget:getChildById('lunarisCharacters'):isVisible() then
									log('problem ' .. size.name .. ' logout the character list stayed')
								end
								nextStep()
							end, 600)
						end, 1500)
					end, 400)
				end, 1500)
			end, 700)
		end,
	}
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

local sizeIndex = 0
local function nextSize()
	sizeIndex = sizeIndex + 1
	local size = SIZES[sizeIndex]
	if not size then
		log('DONE')
		scheduleEvent(function() g_app.exit() end, 500)
		return
	end
	local function go()
		scheduleEvent(function() scenarios(size, nextSize) end, 1500)
	end
	if not size.w then
		if not g_window.isMaximized() then
			log('maximize')
			scheduleEvent(go, 800)
		else
			go()
		end
		return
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

-- after the launch screen is gone and the news, events and boosted have had time to arrive (the hints come 6 s after
-- the start)
local function waitForScreen(tries)
	local root = screen()
	if (not root or not root:isVisible() or rootWidget:getChildById('launchOverlay')) and tries < 300 then
		scheduleEvent(function() waitForScreen(tries + 1) end, 100)
		return
	end
	log('start')
	scheduleEvent(nextSize, 9000)
end

function LoginPreview.init()
	scheduleEvent(function() waitForScreen(0) end, 500)
end
