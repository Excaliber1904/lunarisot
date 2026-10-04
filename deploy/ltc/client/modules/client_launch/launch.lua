-- LunarisOT's launch (client launch chat, 2026-10-04; brief A, B, C; deploy/CLIENT-LAUNCH-RESEARCH.md 1.6-1.9, 2, 3).
-- init.lua loads the libraries, then this module, and ends with LunarisLaunch.start(loadModules): the window shows our
-- painting at once; the update check runs (a signed feed, LunarisFeed; at most a few seconds); an update downloads with
-- What's Coming beside its progress and applies, with one restart only when a file this session already loaded
-- changed; What's New shows once per new version; then the client's modules load under the painting and it fades into
-- the login screen. Nothing here can keep the client from starting: any failure says one calm line and plays the
-- installed version. Only an update its signed release marks as required, and that fails, stops with the Downloads
-- page.

LunarisLaunch = {}
local L = LunarisLaunch

local ROOT = '.lunaris-update/'
local CHECK_SECONDS = 5
local SEEN_KEY = 'lunaris-whats-new-seen'

local overlay
local loadModulesFn
local started = false
local loaded = false
local installedPayload

local function log(text)
	g_logger.info('[update] ' .. text)
end
local function warn(text)
	g_logger.warning('[update] ' .. text)
end
local function child(id)
	return overlay and overlay:recursiveGetChildById(id)
end

-- "12.4 MB"
local function megabytes(bytes)
	return string.format('%.1f MB', (tonumber(bytes) or 0) / 1000000)
end

-- the words of a text in lines no wider than width, measured in the label's own font (word wrap cuts the last word)
local measure
local function wrap(text, width, font)
	if not measure then
		measure = g_ui.createWidget('Label', rootWidget)
		measure:setVisible(false)
		measure:setTextAutoResize(true)
	end
	measure:setFont(font or 'verdana-11px-rounded')
	local lines, line = {}, ''
	for word in tostring(text):gmatch('%S+') do
		local try = line == '' and word or (line .. ' ' .. word)
		measure:setText(try)
		if line ~= '' and measure:getTextSize().width > width then
			lines[#lines + 1] = line
			line = word
		else
			line = try
		end
	end
	if line ~= '' then
		lines[#lines + 1] = line
	end
	return lines
end

-- the logo and the line under it, scaled with the window (as the login screen's)
local function layout()
	if not overlay then
		return
	end
	local w, h = rootWidget:getWidth(), rootWidget:getHeight()
	local logoW = math.max(420, math.min(760, math.floor(w * 0.36)))
	local logo = child('logo')
	logo:setSize({ width = logoW, height = math.floor(logoW * 150 / 540) })
	local notes = child('notesPanel')
	local panelW = math.min(640, w - 40)
	notes:setWidth(panelW)
	child('progressBox'):setWidth(panelW)
	if notes:isVisible() then
		-- the logo small at the top, the panel under it
		logo:setSize({ width = 420, height = math.floor(420 * 150 / 540) })
		logo:setMarginTop(math.max(8, math.floor(h * 0.03)))
		notes:setMarginTop(logo:getMarginTop() + logo:getHeight() + 10)
		child('pill'):setVisible(false)
		child('line'):setVisible(false)
		child('status'):setVisible(false)
	else
		logo:setMarginTop(math.floor(h * 0.30) - math.floor(logo:getHeight() / 2))
		child('pill'):setVisible(true)
		child('line'):setVisible(true)
		child('status'):setVisible(true)
	end
end

local function setStatus(pill, status)
	if not overlay then
		return
	end
	if pill then
		child('pill'):setText(pill)
	end
	child('status'):setText(status or '')
end

-- the thin gold line: a share of the work done (0-1), or nil for a gentle moving glint while something loads
local glint
local function setLine(share)
	if not overlay then
		return
	end
	if glint then
		removeEvent(glint)
		glint = nil
	end
	local fill = child('lineFill')
	local width = child('line'):getWidth()
	if share then
		fill:setMarginLeft(0)
		fill:setWidth(math.floor(width * math.max(0, math.min(1, share))))
		return
	end
	local step = 0
	fill:setWidth(math.floor(width / 4))
	glint = cycleEvent(function()
		step = (step + 6) % (width + math.floor(width / 4))
		fill:setMarginLeft(step - math.floor(width / 4))
	end, 30)
end

-- 1. What's Coming / What's New: one release of the signed notes per page
local pages, page, onContinue
local KIND_LABELS = { added = 'New', changed = 'Changed', fixed = 'Fixed', removed = 'Removed' }
local KIND_COLORS = { added = '#e8c66a', changed = '#7fa2ff', fixed = '#7fd49b', removed = '#c9cfe6' }

-- "Sat 14 Nov 2026" (English names whatever the computer's language)
local DAYS = { 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat' }
local MONTHS = { 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec' }
local function formatDate(iso)
	local y, m, d = tostring(iso):match('^(%d+)-(%d+)-(%d+)$')
	if not y then
		return tostring(iso)
	end
	local t = os.date('*t', os.time({ year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = 12 }))
	return string.format('%s %d %s %d', DAYS[t.wday], t.day, MONTHS[t.month], t.year)
end

local function showPage()
	local release = pages[page]
	if not release then
		return
	end
	local inner = child('notesPanel'):getWidth() - 32
	child('notesHeading'):setText(formatDate(release.date) .. '  -  ' .. tostring(release.title))
	local intro = child('notesIntro')
	local introLines = wrap(release.intro, inner)
	intro:setText(table.concat(introLines, '\n'))
	intro:setHeight(#introLines * 14)
	local box = child('notesItems')
	box:destroyChildren()
	local y = 0
	for _, section in ipairs(release.sections or {}) do
		for _, item in ipairs(section.items or {}) do
			local row = g_ui.createWidget('LaunchItem', box)
			local badge = row:getChildById('badge')
			badge:setText(tr(KIND_LABELS[section.kind] or 'New'))
			badge:setBackgroundColor(KIND_COLORS[section.kind] or '#e8c66a')
			local textLines = wrap(item.text, inner - 74)
			row:getChildById('text'):setText(table.concat(textLines, '\n'))
			local rowH = math.max(15, #textLines * 14)
			row:addAnchor(AnchorLeft, 'parent', AnchorLeft)
			row:addAnchor(AnchorRight, 'parent', AnchorRight)
			row:addAnchor(AnchorTop, 'parent', AnchorTop)
			row:setMarginTop(y)
			row:setHeight(rowH)
			row:getChildById('text'):setHeight(rowH)
			y = y + rowH + 6
		end
	end
	-- the panel fits its page (at least the intro and the buttons)
	local panel = child('notesPanel')
	panel:setHeight(34 + 16 + 6 + intro:getHeight() + 10 + y + 52)
	child('olderButton'):setEnabled(page < #pages)
	child('newerButton'):setEnabled(page > 1)
	child('pageLabel'):setText(string.format('%d of %d', page, #pages))
	local several = #pages > 1
	child('olderButton'):setVisible(several)
	child('newerButton'):setVisible(several)
	child('pageLabel'):setVisible(several)
end

local function showNotes(title, releases, withContinue, continueFn)
	if not overlay or type(releases) ~= 'table' or #releases == 0 then
		return false
	end
	pages, page, onContinue = releases, 1, continueFn
	child('notesTitle'):setText(title)
	child('notesPanel'):setVisible(true)
	child('continueButton'):setVisible(withContinue)
	if withContinue then
		child('continueButton'):focus()
	end
	layout()
	showPage()
	return true
end

local function hideNotes()
	if overlay then
		child('notesPanel'):setVisible(false)
		child('progressBox'):setVisible(false)
		layout()
	end
end

-- 2. loading the client under the painting, then into the login screen
function L.load()
	if loaded then
		return
	end
	loaded = true
	hideNotes()
	setStatus(tr('Launching...'), tr('Loading the game files'))
	setLine(nil)
	-- one frame for the line to show, then the modules (the upstream one-shot load), then the login screen
	addEvent(function()
		local t0 = g_clock.realMillis()
		local ok, err = pcall(loadModulesFn)
		if not ok then
			warn('loading the modules failed: ' .. tostring(err))
		end
		log(string.format('modules loaded in %d ms', g_clock.realMillis() - t0))
		signalcall(g_app.onUpdateFinished, g_app)
		if overlay then
			overlay:raise()
			setLine(1)
			g_effects.fadeOut(overlay, 500)
			scheduleEvent(function()
				if glint then
					removeEvent(glint)
					glint = nil
				end
				if overlay then
					overlay:destroy()
					overlay = nil
				end
			end, 600)
		end
	end)
end

-- What's New once per new version (the signed notes of the installed release), then the load
function L.whatsNewThenLoad(payload)
	payload = payload or installedPayload
	local notes = type(payload) == 'table' and payload.notes
	if type(notes) == 'table' and type(notes.current) == 'string' and type(notes.releases) == 'table'
		and g_settings.getString(SEEN_KEY) ~= notes.current then
		local shown = showNotes(tr("What's New"), notes.releases, true, function()
			g_settings.set(SEEN_KEY, notes.current)
			g_configs.saveSettings()
			L.load()
		end)
		if shown then
			return
		end
	end
	L.load()
end

-- the notes of the installed release, for What's New and the What's New button (nil when none)
function L.installedNotes()
	return type(installedPayload) == 'table' and installedPayload.notes or nil
end

-- 3. the update
local function clearLock()
	if LunarisFS.exists(ROOT .. 'check.lock') then
		LunarisFS.delete(ROOT .. 'check.lock')
	end
end

-- a required update that failed: no playing on old files the server can't work with
local function stopRequired(why)
	warn('a required update failed: ' .. tostring(why))
	clearLock()
	hideNotes()
	child('pill'):setVisible(false)
	child('line'):setVisible(false)
	child('status'):setVisible(false)
	local text = child('stopText')
	text:setText(table.concat(wrap(tr('This update is needed to play, and it could not be installed. Download the Lunaris Client again from the Downloads page, then start it.'), 480), '\n'))
	child('stopPanel'):setVisible(true)
	child('downloadsButton').onClick = function()
		g_platform.openUrl(Services.downloads or Services.websites or '')
	end
	child('exitButton').onClick = function()
		g_app.exit()
	end
end

local function couldNotUpdate(why, payload)
	warn(why)
	clearLock()
	hideNotes()
	setStatus(tr('Launching...'), tr('Could not check for updates. Playing the installed version.'))
	scheduleEvent(function()
		L.whatsNewThenLoad(payload)
	end, 1600)
end

local function restart()
	log('restarting into the new version')
	setStatus(tr('Restarting...'), tr('The update is in place. Starting the new version.'))
	setLine(1)
	-- the new process waits for this one to end before it reads the settings (lunaris_boot.lua)
	LunarisFS.write(ROOT .. 'restart.lua', 'return ' .. LunarisFS.serialize({ pid = g_platform.getProcessId() }))
	clearLock()
	scheduleEvent(function()
		g_platform.spawnProcess(LunarisFS.work .. 'LunarisClient.exe', {})
		g_app.exit()
	end, 400)
end

local function update(feed, check, installed)
	local payload = check.payload
	log(string.format('update to serial %s (%s)', tostring(payload.serial), tostring(payload.label)))
	-- What's Coming: the new release's notes beside the progress
	local notes = type(payload.notes) == 'table' and payload.notes.releases
	if not showNotes(tr("What's Coming"), notes, false) then
		setStatus(tr('Updating...'), '')
	end
	child('progressBox'):setVisible(true)
	child('progressPercent'):setText('0%')
	child('progressDetail'):setText(tr('Checking what changed...'))
	local function fail(why)
		if payload.required then
			stopRequired(why)
		else
			couldNotUpdate('the update did not install: ' .. tostring(why), installed and installed.payload)
		end
	end
	LunarisFeed.plan(feed, check, installed, 10, function(plan, why)
		if not plan then
			fail(why)
			return
		end
		log(string.format('%d files to download (%s), %d to drop, %d kept', #plan.downloads, megabytes(plan.bytes), #plan.drops, plan.kept))
		local track = child('progressTrack')
		LunarisFeed.download(feed, plan, function(done, total, speed)
			if not overlay then
				return
			end
			local share = total > 0 and done / total or 1
			child('progressFill'):setWidth(math.floor(track:getWidth() * share))
			child('progressPercent'):setText(string.format('%d%%', math.floor(share * 100)))
			local detail = megabytes(done) .. ' of ' .. megabytes(total)
			if speed and speed > 0 then
				detail = detail .. '  -  ' .. megabytes(speed) .. '/s'
			end
			child('progressDetail'):setText(detail)
		end, function(ok, err)
			if not ok then
				LunarisFeed.cleanStaging(plan)
				fail(err)
				return
			end
			child('progressDetail'):setText(tr('Installing the update...'))
			addEvent(function()
				local installedOk, installErr = LunarisFeed.install(check, plan)
				if not installedOk then
					fail(installErr)
					return
				end
				installedPayload = payload
				clearLock()
				if plan.needsRestart then
					restart()
				else
					hideNotes()
					L.whatsNewThenLoad(payload)
				end
			end)
		end)
	end)
end

function L.checkForUpdates()
	local feed = Services and Services.update or ''
	local channel = LunarisKeys and LunarisKeys.channel
	local trusted = LunarisKeys and LunarisKeys.trusted or {}
	if feed == '' or not channel or next(trusted) == nil then
		L.whatsNewThenLoad()
		return
	end
	-- HTTPS only; plain HTTP to this computer for the test channel's local feed
	local isLocal = feed:find('^http://127%.0%.0%.1[:/]') or feed:find('^http://localhost[:/]')
	if not feed:find('^https://') and not (isLocal and channel == 'test') then
		warn('the update feed is not HTTPS: no update check')
		L.whatsNewThenLoad()
		return
	end
	-- a start that stopped during the last check skips this one (a crash in the update path never loops)
	if LunarisFS.exists(ROOT .. 'check.lock') then
		warn('the last start stopped during an update check: skipped this time')
		clearLock()
		L.whatsNewThenLoad()
		return
	end
	LunarisFS.write(ROOT .. 'check.lock', 'started')
	setStatus(tr('Launching...'), tr('Checking for updates'))
	setLine(nil)
	local installed, why = LunarisFeed.readInstalled(channel, trusted)
	if installed then
		installedPayload = installed.payload
	else
		log('no baseline (' .. tostring(why) .. '): every file is compared by its SHA-256')
	end
	local answered = false
	local watchdog = scheduleEvent(function()
		if not answered then
			answered = true
			couldNotUpdate('no answer from the update feed within ' .. (CHECK_SECONDS + 1) .. ' seconds', installedPayload)
		end
	end, (CHECK_SECONDS + 1) * 1000)
	LunarisFeed.check(feed, channel, trusted, installed, CHECK_SECONDS, function(result)
		if answered then
			return
		end
		answered = true
		removeEvent(watchdog)
		if result.status == 'update' then
			update(feed, result, installed)
		elseif result.status == 'none' then
			clearLock()
			log('up to date (serial ' .. tostring(result.payload.serial) .. ')')
			L.whatsNewThenLoad(result.payload)
		else
			couldNotUpdate('no update: ' .. tostring(result.why), installedPayload)
		end
	end)
end

-- without any screen (the launch screen itself failed): the modules, then the login screen; the client always starts
local function loadPlain()
	loaded = true
	local ok, err = pcall(loadModulesFn)
	if not ok then
		warn('loading the modules failed: ' .. tostring(err))
	end
	signalcall(g_app.onUpdateFinished, g_app)
end

local function startOverlay()
	-- the fonts and styles the screen uses (OTClient loads them later, with the client module; loaded here once, the
	-- client module finds them in)
	g_modules.ensureModuleLoaded('client_styles')
	overlay = g_ui.displayUI('launch')
	layout()
	connect(rootWidget, { onGeometryChange = layout })
	child('olderButton').onClick = function()
		if page < #pages then
			page = page + 1
			showPage()
		end
	end
	child('newerButton').onClick = function()
		if page > 1 then
			page = page - 1
			showPage()
		end
	end
	child('continueButton').onClick = function()
		if onContinue then
			local fn = onContinue
			onContinue = nil
			fn()
		end
	end
	-- Enter is Continue too
	overlay.onKeyDown = function(_, keyCode)
		if keyCode == KeyEnter and onContinue and child('continueButton'):isVisible() then
			child('continueButton').onClick()
			return true
		end
		return false
	end
	overlay:focus()
	setStatus(tr('Launching...'), '')
end

function L.start(loadModules)
	if started then
		return
	end
	started = true
	loadModulesFn = loadModules
	local ok, err = pcall(startOverlay)
	if not ok or not overlay then
		warn('the launch screen failed: ' .. tostring(err))
		if overlay then
			pcall(function() overlay:destroy() end)
			overlay = nil
		end
		addEvent(loadPlain)
		return
	end
	-- the window shows once init.lua returns: the check starts with the first frame (a failure anywhere in it still
	-- starts the client)
	addEvent(function()
		local okCheck, errCheck = pcall(L.checkForUpdates)
		if not okCheck then
			warn('the update check failed: ' .. tostring(errCheck))
			if not loaded then
				L.load()
			end
		end
	end)
end

function L.init()
end

function L.terminate()
	disconnect(rootWidget, { onGeometryChange = layout })
	if glint then
		removeEvent(glint)
		glint = nil
	end
	if measure then
		measure:destroy()
		measure = nil
	end
	if overlay then
		overlay:destroy()
		overlay = nil
	end
end
