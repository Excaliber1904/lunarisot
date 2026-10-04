-- Lunaris Client launch preview (test only: build-ltc.ps1 -TestMods, never shipped; client launch chat, 2026-10-04).
-- Runs the real launch screens (modules/client_launch/ui.lua and launch.lua, loaded afresh for each scenario) with
-- made-up release notes and a stubbed update feed, at several window sizes, so deploy/ltc/feasibility/launch-preview.ps1
-- can take a picture of each: "[PREVIEW] shot <size> <scenario>" when a screen is ready. Nothing is downloaded, no file
-- of the client is written, the "What's New seen" setting is put back. It also logs every visible widget's place
-- ("[PREVIEW] geo ...") and each text that does not fit its box or a part outside its card ("[PREVIEW] problem ...").
LaunchPreview = {}

local function log(text)
	g_logger.warning('[PREVIEW] ' .. text)
end

local SEEN_KEY = 'lunaris-whats-new-seen'

-- the client starts maximized (the owner's screen); after a resize OTClient's maximize does nothing, so that one first
local SIZES = {
	{ name = 'max' },
	{ name = '1920x1080', w = 1920, h = 1080 },
	{ name = '1366x768', w = 1366, h = 768 },
	{ name = '1280x800', w = 1280, h = 800 },
	{ name = '1020x644', w = 1020, h = 644 },
}

-- release notes as players would see them (newest first)
local function release(id, date, title, intro, sections)
	return { id = id, version = id, date = date, title = title, intro = intro, sections = sections }
end
local function items(kind, list)
	local out = {}
	for i, text in ipairs(list) do
		out[i] = { area = 'Client', key = kind .. i, text = text }
	end
	return { kind = kind, items = out }
end
local BETA = release('beta-opens', '2026-11-14', 'The Beta Opens', 'Welcome to the LunarisOT beta. Here is what changed in the Lunaris Client.', {
	items('added', { 'The client updates itself: only changed files download, each one checked.', "A What's New screen after every update.", 'Options: Ask Before Buying, Quick Loot Nearby Corpses, Auto Loot.' }),
	items('changed', { "The login screen and the character list in LunarisOT's own look.", 'Your saved password is gone: use Remember Me on This Device.' }),
	items('fixed', { 'Helper presets with a colon in the name no longer vanish.', 'The character list shows the world as Optional PvP.' }),
})
local FORGE = release('forge-fixes', '2026-11-02', 'Forge Fixes', 'Two fixes for the Exaltation Forge.', {
	items('fixed', { 'The client no longer closes when you click an item in the Forge.', 'Forge prices above two billion gold show correctly.' }),
})
local WHEEL = release('wheel-of-destiny', '2026-10-28', 'The Wheel of Destiny', 'Your Wheel of Destiny, in a window of our own.', {
	items('added', { 'The Wheel of Destiny: points, gems and presets.' }),
	items('removed', { 'The old wheel window.' }),
})
local START = release('first-release', '2026-10-20', 'The First Release', 'The Lunaris Client.', {
	items('added', { 'The Lunaris Client.' }),
})
local LONG = release('big-update', '2026-11-21', 'A Big Update', 'A long list, to see how the screen handles twelve items, some of them on two lines.', {
	items('added', { 'Quick Loot Nearby Corpses gathers the loot of every corpse around you with one click, gold first.', 'Ask Before Buying asks once before any purchase above the amount you set.', 'Auto Loot.', 'Repair Files checks every file of the client and fixes broken ones.' }),
	items('changed', { 'Recordings now have a guide on the website.', 'The Helper window remembers its place on the screen for each character.', 'Stay Logged In for Session.' }),
	items('fixed', { 'The minimap no longer jumps after a teleport.', 'Party shared experience shows the right members.', 'Market offers with an amount above 65,535 show correctly.' }),
	items('removed', { 'The language picker at the first start: English only for now.', 'Old saved passwords.' }),
})
local NOTES = {
	three = { BETA, FORGE, WHEEL },
	four = { BETA, FORGE, WHEEL, START },
	long = { LONG, BETA, START },
}

-- scenarios: what the stubbed feed answers and what is pictured
local SCENARIOS = {
	-- "Checking for updates" with the glint, then (no answer within 6 s) "Could not check ..." and the load
	{ name = 'checking', check = 'hold', shots = { { 'checking', 900 }, { 'no-answer', 6700 } }, finish = 9800 },
	{ name = 'coming', check = 'update', notes = 'three', installed = 'forge-fixes', download = 0.4 },
	{ name = 'coming-long', check = 'update', notes = 'long', installed = 'first-release', download = 0.72 },
	{ name = 'update-no-notes', check = 'update', download = 0.55 },
	{ name = 'notes-pages', check = 'none', notes = 'four', seen = 'first-release' },
	{ name = 'notes-page2', check = 'none', notes = 'four', seen = 'first-release', older = 1 },
	{ name = 'notes-one', check = 'none', notes = 'four', seen = 'forge-fixes' },
	{ name = 'notes-long', check = 'none', notes = 'long', seen = 'first-release' },
	{ name = 'notes-long-last', check = 'none', notes = 'long', seen = 'first-release', older = 9 },
	{ name = 'stop', check = 'update', notes = 'three', installed = 'forge-fixes', required = true, planFails = true },
	-- an update downloaded that did not install: "The update could not be installed ..." (not "Could not check ...")
	{ name = 'install-failed', check = 'update', notes = 'three', installed = 'forge-fixes', download = 1, downloaded = true },
}

local saved = {}
local function stub(tbl, key, value)
	saved[#saved + 1] = { tbl, key, tbl[key] }
	tbl[key] = value
end
local function unstubAll()
	for i = #saved, 1, -1 do
		local s = saved[i]
		s[1][s[2]] = s[3]
	end
	saved = {}
end

local function stubFeed(sc)
	local files = {}
	local realFS = LunarisFS
	stub(_G, 'LunarisFS', {
		work = realFS.work,
		exists = function(p) return files[p] ~= nil end,
		delete = function(p) files[p] = nil return true end,
		write = function(p, content) files[p] = content return true end,
		serialize = realFS.serialize,
	})
	stub(_G, 'Services', setmetatable({ update = 'http://127.0.0.1:9/', downloads = 'http://localhost:8080/downloads' }, { __index = Services }))
	stub(_G, 'LunarisKeys', { channel = 'test', trusted = { preview = 'preview' } })
	local notes = sc.notes and { current = NOTES[sc.notes][1].id, releases = NOTES[sc.notes] } or nil
	stub(_G, 'LunarisFeed', {
		readInstalled = function()
			if sc.installed then
				return { payload = { serial = 1, notes = { current = sc.installed, releases = {} } } }
			end
			return nil, 'preview: no baseline'
		end,
		check = function(_, _, _, _, _, callback)
			if sc.check == 'hold' then
				return
			end
			addEvent(function()
				callback({ status = sc.check, payload = { serial = 202611140000, label = 'preview', required = sc.required, notes = notes } })
			end)
		end,
		plan = function(_, _, _, _, callback)
			addEvent(function()
				if sc.planFails then
					callback(nil, 'preview: the plan failed')
				else
					callback({ downloads = {}, drops = {}, kept = 0, bytes = 31800000, needsRestart = false })
				end
			end)
		end,
		download = function(_, _, progress, done)
			addEvent(function()
				progress(math.floor(31800000 * (sc.download or 0)), 31800000, 4200000)
				if sc.downloaded then
					done(true)
				end
			end)
		end,
		cleanStaging = function() end,
		install = function() return false, 'preview' end,
	})
	-- nothing in the client may react to the preview's "update finished"
	stub(g_app, 'onUpdateFinished', nil)
	stub(g_platform, 'openUrl', function() end)
end

-- every visible widget of the launch screen: its place, and the problems a picture may hide
local function dump(size, sc)
	local overlay = rootWidget:recursiveGetChildById('launchOverlay')
	if not overlay then
		log('problem ' .. size .. ' ' .. sc .. ' no launch screen')
		return
	end
	local W, H = rootWidget:getWidth(), rootWidget:getHeight()
	log(string.format('window %s %s %dx%d', size, sc, W, H))
	local card = overlay:getChildById('card')
	local cardRect = card and card:isVisible() and card:getRect()
	local function walk(widget, path, depth)
		for i, c in ipairs(widget:getChildren()) do
			if c:isVisible() then
				local id = c:getId()
				if id == '' or id:find('^widget') then
					id = path .. '#' .. i
				end
				local r = c:getRect()
				local text = c.getText and c:getText() or ''
				log(string.format('geo %s %s %s %d %d %d %d %s', size, sc, id, r.x, r.y, r.width, r.height, (text:gsub('\n', ' | '))))
				if text ~= '' and c.getTextSize then
					local ts = c:getTextSize()
					if ts.width > r.width + 1 or ts.height > r.height + 1 then
						log(string.format('problem %s %s %s text %dx%d in %dx%d', size, sc, id, ts.width, ts.height, r.width, r.height))
					end
				end
				if cardRect and depth > 0 then
					if r.x < cardRect.x or r.y < cardRect.y or r.x + r.width > cardRect.x + cardRect.width or r.y + r.height > cardRect.y + cardRect.height then
						log(string.format('problem %s %s %s outside the card', size, sc, id))
					end
				end
				-- OTClient pulls a part that sticks out of its parent back in: none may
				if widget ~= overlay then
					local pr = widget:getRect()
					if r.x < pr.x or r.y < pr.y or r.x + r.width > pr.x + pr.width or r.y + r.height > pr.y + pr.height then
						log(string.format('problem %s %s %s outside its parent %s', size, sc, id, path))
					end
				end
				if r.x < 0 or r.y < 0 or r.x + r.width > W or r.y + r.height > H then
					if id ~= 'art' and id ~= 'cardShadow' and id ~= 'shade' then
						log(string.format('problem %s %s %s outside the window', size, sc, id))
					end
				end
				if id ~= 'line' and id ~= 'progressTrack' then
					walk(c, id, (id == 'card' or depth > 0) and depth + 1 or 0)
				end
			end
		end
	end
	walk(overlay, 'overlay', 0)
end

local function runScenario(size, sc, nextStep)
	-- the module's code afresh: its screen state starts over
	dofile('/modules/client_launch/ui.lua')
	dofile('/modules/client_launch/launch.lua')
	stubFeed(sc)
	g_settings.set(SEEN_KEY, sc.seen or '')
	LunarisLaunch.start(function() end)
	local shots = sc.shots or { { sc.name, 900 } }
	for _, shot in ipairs(shots) do
		scheduleEvent(function()
			dump(size.name, shot[1])
			log('shot ' .. size.name .. ' ' .. shot[1])
		end, shot[2])
	end
	if sc.older then
		scheduleEvent(function()
			local overlay = rootWidget:recursiveGetChildById('launchOverlay')
			for _ = 1, sc.older do
				local button = overlay and overlay:recursiveGetChildById('olderButton')
				if button and button:isVisible() and button:isEnabled() then
					button.onClick()
				end
			end
		end, 500)
	end
	scheduleEvent(function()
		LunarisLaunch.terminate()
		unstubAll()
		nextStep()
	end, sc.finish or 2300)
end

local sizeIndex, scenarioIndex = 0, 0
local seenBefore
local function nextSize()
	sizeIndex = sizeIndex + 1
	local size = SIZES[sizeIndex]
	if not size then
		g_settings.set(SEEN_KEY, seenBefore or '')
		log('DONE')
		scheduleEvent(function() g_app.exit() end, 500)
		return
	end
	scenarioIndex = 0
	local function nextScenario()
		scenarioIndex = scenarioIndex + 1
		local sc = SCENARIOS[scenarioIndex]
		if not sc then
			nextSize()
			return
		end
		runScenario(size, sc, nextScenario)
	end
	if not size.w then
		-- the runner maximizes the window (Windows' ShowWindow): the client may start at the size it was left at
		if not g_window.isMaximized() then
			log('maximize')
			scheduleEvent(nextScenario, 2000)
		else
			scheduleEvent(nextScenario, 1200)
		end
		return
	end
	-- a maximized window takes no size: the runner restores it first (Windows' ShowWindow), then the size
	local function resize()
		g_window.move({ x = 40, y = 40 })
		g_window.resize({ width = size.w, height = size.h })
		scheduleEvent(nextScenario, 1200)
	end
	if g_window.isMaximized() then
		log('restore')
		scheduleEvent(resize, 1500)
	else
		resize()
	end
end

local function waitForLogin(tries)
	if rootWidget:recursiveGetChildById('launchOverlay') or tries < 20 then
		scheduleEvent(function() waitForLogin(tries + 1) end, 100)
		return
	end
	seenBefore = g_settings.getString(SEEN_KEY)
	log('start')
	nextSize()
end

function LaunchPreview.init()
	scheduleEvent(function() waitForLogin(0) end, 500)
end
