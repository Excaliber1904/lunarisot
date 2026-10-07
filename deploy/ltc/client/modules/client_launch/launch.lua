-- LunarisOT's launch (client launch chat, 2026-10-04; brief A, B, C; deploy/CLIENT-LAUNCH-RESEARCH.md 1.6-1.9, 2, 3).
-- init.lua loads the libraries, then this module, and ends with LunarisLaunch.start(loadModules): the window shows our
-- painting at once; the update check runs (a signed feed, LunarisFeed; at most a few seconds); an update downloads with
-- What's Coming beside its progress and applies, with one restart only when a file this session already loaded
-- changed; What's New shows once per new version; then the client's modules load under the painting and it fades into
-- the login screen. Nothing here can keep the client from starting: any failure says one calm line and plays the
-- installed version. Only an update its signed release marks as required, and that fails, stops with the Downloads
-- page.
-- The screen (owner 2026-10-04: readable, fitting the painting, symmetrical, crisp): everything is centred on the
-- window, which is the painting's and its moon's middle; the logo sits on the moon, the launch line under it, a card in
-- the valley below. Sizes come in four steps by the window's size (ui.lua), each part drawn for its step.

LunarisLaunch = {}
local L = LunarisLaunch
local U = LunarisUi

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

-- 1. the screen: its state, drawn by layout() at the window's size
local view = {
	-- 'launch' (the line under the moon), 'notes' (What's New), 'coming' (What's Coming beside the download), 'stop'
	mode = 'launch',
	pill = 'Launching...',
	status = '',
	-- the line: a share of the work done (0-1), or nil for a glint running along it while something loads
	share = nil,
	title = '',
	releases = nil,
	page = 1,
	pages = nil,
	several = false,
	onContinue = nil,
	progressLabel = '',
	progressShare = 0,
	progressDetail = '',
	stopText = '',
}
local step

-- the parts drawn per size step, and their styles (data/styles/42-lunaris-ui.otui)
local STYLED = {
	pill = 'LunarisUiPill', line = 'LunarisUiTrack', lineFill = 'LunarisUiFill', card = 'LunarisUiCard',
	band = 'LunarisUiBand', progressTrack = 'LunarisUiTrack', progressFill = 'LunarisUiFill',
	olderButton = 'LunarisUiNavyButton', newerButton = 'LunarisUiNavyButton', exitButton = 'LunarisUiNavyButton',
	continueButton = 'LunarisUiGoldButton', downloadsButton = 'LunarisUiGoldButton',
}

local function P(value)
	return U.px(step, value)
end

local function applyStep(newStep)
	step = newStep
	for id, style in pairs(STYLED) do
		child(id):setStyle(style .. step.name)
	end
	child('cornerLeft'):setImageSource('/images/lunaris/ui/corner_' .. step.name .. '_l')
	child('cornerRight'):setImageSource('/images/lunaris/ui/corner_' .. step.name .. '_r')
end

-- "Saturday 14 November 2026" (English names whatever the computer's language)
local DAYS = { 'Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday' }
local MONTHS = { 'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December' }
local function formatDate(iso)
	local y, m, d = tostring(iso):match('^(%d+)-(%d+)-(%d+)$')
	if not y then
		return tostring(iso or '')
	end
	local t = os.date('*t', os.time({ year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = 12 }))
	return string.format('%s %d %s %d', DAYS[t.wday], t.day, MONTHS[t.month], t.year)
end

-- the logo on the moon, a little wider than the moon (one of its pictures, shown pixel for pixel)
local function logoOnMoon(w, h, moonY)
	local width, height = U.logo(child('logo'), math.max(360, math.min(w - 40, U.logoWidth(w, h))))
	return width, height, math.floor(w / 2 - width / 2), math.floor(moonY - height / 2)
end

-- the line: the gold fill for a share, or the glint going back and forth along it (always inside the line: OTClient
-- pulls a part that sticks out of its parent back in)
local glintEvent
local function moveGlint()
	local line, glint = child('line'), child('lineGlint')
	if not line or not glint then
		return
	end
	local r = line:getRect()
	local inner = r.width - 2
	local gw = math.floor(inner * 0.3)
	local t = (g_clock.millis() % 2400) / 1200
	if t > 1 then
		t = 2 - t
	end
	t = t * t * (3 - 2 * t)
	U.place(glint, r.x + 1 + math.floor((inner - gw) * t), r.y + 1, gw, r.height - 2)
end

local function drawLine()
	if not overlay or not step then
		return
	end
	local line, fill, glint = child('line'), child('lineFill'), child('lineGlint')
	local r = line:getRect()
	if view.share then
		if glintEvent then
			removeEvent(glintEvent)
			glintEvent = nil
		end
		glint:setVisible(false)
		local fw = math.floor((r.width - 2) * math.max(0, math.min(1, view.share)))
		fill:setVisible(fw >= r.height - 2)
		U.place(fill, r.x + 1, r.y + 1, fw, r.height - 2)
	else
		fill:setVisible(false)
		glint:setVisible(true)
		if not glintEvent then
			glintEvent = cycleEvent(moveGlint, 20)
		end
		moveGlint()
	end
end

local function drawProgress()
	if not overlay or not step or view.mode ~= 'coming' then
		return
	end
	child('progressLabel'):setText(view.progressLabel)
	child('progressDetail'):setText(view.progressDetail)
	local r = child('progressTrack'):getRect()
	local fill = child('progressFill')
	local fw = math.floor((r.width - 2) * math.max(0, math.min(1, view.progressShare)))
	fill:setVisible(fw >= r.height - 2)
	U.place(fill, r.x + 1, r.y + 1, fw, r.height - 2)
end

-- the launch line and its words under the moon (a soft dark patch behind them)
local function layoutLaunch(w, h, moonY, moonR, logoBottom)
	local pill, line, status = child('pill'), child('line'), child('status')
	for _, id in ipairs({ 'pill', 'line', 'status', 'shade' }) do
		child(id):setVisible(true)
	end
	for _, id in ipairs({ 'card', 'cardShadow', 'band' }) do
		child(id):setVisible(false)
	end
	pill:setText(view.pill)
	U.setText(status, 'status', step)
	local lines = U.wrap(view.status, P(640), 'status', step)
	status:setText(table.concat(lines, '\n'))
	local statusH = #lines > 0 and status:getTextSize().height or 0
	local lineW = P(360)
	local groupH = step.pill + P(18) + step.track + (statusH > 0 and P(14) + statusH or 0)
	local top = math.max(logoBottom + P(14), math.min(moonY + moonR + P(36), h - P(28) - groupH))
	local cx = math.floor(w / 2)
	U.place(pill, cx - P(115), top, P(230), step.pill)
	U.place(line, cx - lineW / 2, top + step.pill + P(18), lineW, step.track)
	U.place(status, cx - P(330), top + step.pill + P(18) + step.track + P(14), P(660), statusH)
	local shadeW, shadeH = math.min(P(940), w), math.min(groupH + P(160), h)
	local shadeY = math.max(0, math.min(h - shadeH, top + groupH / 2 - shadeH / 2))
	U.place(child('shade'), cx - shadeW / 2, shadeY, shadeW, shadeH)
	drawLine()
end

-- 2. What's Coming / What's New: a release per page (a long one goes on over pages)
local BADGES = { added = 'new', changed = 'changed', fixed = 'fixed', removed = 'removed' }

local function releaseItems(release)
	local items = {}
	for _, section in ipairs(type(release.sections) == 'table' and release.sections or {}) do
		for _, item in ipairs(type(section.items) == 'table' and section.items or {}) do
			if type(item) == 'table' and type(item.text) == 'string' then
				items[#items + 1] = { badge = BADGES[section.kind] or 'new', text = item.text }
			end
		end
	end
	return items
end

-- a page's words wrapped for a content width (in the client's Latin-1: the notes come as UTF-8 JSON)
local function measurePage(release, items, first, width)
	local title = U.latin1(release.title)
	local page = {
		heading = U.wrap(first and title or (title .. ' ' .. tr('(continued)')), width, 'heading', step),
		date = formatDate(release.date),
		intro = first and U.wrap(U.latin1(release.intro), width, 'body', step) or {},
		rows = {},
	}
	local textW = width - step.badgeW - P(12)
	for _, item in ipairs(items) do
		page.rows[#page.rows + 1] = { badge = item.badge, lines = U.wrap(U.latin1(item.text), textW, 'body', step) }
	end
	return page
end

-- the height of a page's part of the card: its words and rows, then the controls
local function pageHeight(page, withPager)
	local lb = U.lineHeight('body', step)
	local height = #page.heading * U.lineHeight('heading', step) + P(4) + U.lineHeight('date', step) + P(14)
	if #page.intro > 0 then
		height = height + #page.intro * lb + P(14)
	end
	height = height + 1 + P(14)
	for i, row in ipairs(page.rows) do
		height = height + math.max(step.badgeH, #row.lines * lb) + (i < #page.rows and P(9) or 0)
	end
	height = height + P(24)
	if withPager then
		height = height + step.button + P(12)
	end
	if view.mode == 'coming' then
		height = height + U.lineHeight('label', step) + P(8) + step.track + P(8) + U.lineHeight('note', step)
	else
		height = height + step.button
	end
	return height + P(24)
end

-- the releases as pages that fit in a card part of room's height; a release too long goes on over pages
local function paginate(width, room)
	local pages = {}
	local releases = view.releases or {}
	local several = #releases > 1
	for _, release in ipairs(releases) do
		local items = releaseItems(release)
		local whole = measurePage(release, items, true, width)
		if pageHeight(whole, several) <= room or #items <= 1 then
			pages[#pages + 1] = whole
		else
			several = true
			local start, first = 1, true
			while start <= #items do
				local count = 1
				while start + count <= #items do
					local try = measurePage(release, { unpack(items, start, start + count) }, first, width)
					if pageHeight(try, true) > room then
						break
					end
					count = count + 1
				end
				pages[#pages + 1] = measurePage(release, { unpack(items, start, start + count - 1) }, first, width)
				start = start + count
				first = false
			end
		end
	end
	return pages, #pages > 1
end

local function destroyRows()
	local box = child('items')
	if box then
		box:destroyChildren()
	end
end

-- the card: What's Coming, What's New or a required update that failed
local function layoutCard(w, h, moonY, moonR)
	for _, id in ipairs({ 'pill', 'line', 'status', 'shade' }) do
		child(id):setVisible(false)
	end
	if glintEvent then
		removeEvent(glintEvent)
		glintEvent = nil
	end
	local card = child('card')
	card:setVisible(true)
	child('cardShadow'):setVisible(true)
	local cw = math.min(P(640), w - 32)
	local pad = P(28)
	local inner = cw - 2 * pad
	local overhang = P(12)
	local headTop = step.band - overhang + P(18)
	local margin = P(20)
	local stop = view.mode == 'stop'

	-- the logo stays on the moon when the card fits under it; else it moves up, smaller, to make room
	local logoW, logoH, logoX, logoY = logoOnMoon(w, h, moonY)
	local function roomUnder()
		if view.browse then
			-- (a dialog over the login screen: the whole window's height)
			return h - 2 * margin - overhang - headTop
		end
		return h - margin - (logoY + logoH + P(16) + overhang) - headTop
	end
	local stopLines, partH
	if stop then
		stopLines = U.wrap(view.stopText, inner, 'body', step)
		partH = #stopLines * U.lineHeight('body', step) + P(24) + step.button + P(24)
		if partH > roomUnder() then
			logoW, logoH = U.logo(child('logo'), math.min(logoW, P(340)))
			logoX, logoY = math.floor(w / 2 - logoW / 2), P(14)
		end
	else
		view.pages, view.several = paginate(inner, roomUnder())
		if #view.pages > #(view.releases or {}) then
			logoW, logoH = U.logo(child('logo'), math.min(logoW, P(340)))
			logoX, logoY = math.floor(w / 2 - logoW / 2), P(14)
			view.pages, view.several = paginate(inner, roomUnder())
		end
		view.page = math.max(1, math.min(view.page, #view.pages))
		partH = 0
		for _, page in ipairs(view.pages) do
			partH = math.max(partH, pageHeight(page, view.several))
		end
	end
	U.place(child('logo'), logoX, logoY, logoW, logoH)
	child('logo'):setVisible(not view.browse)

	-- the card under the moon when there is room, never over the logo, never past the window's foot
	local cardH = headTop + partH
	local topMin = logoY + logoH + P(16) + overhang
	local top = math.max(topMin, math.min(math.floor(moonY + moonR) + P(26) + overhang, h - margin - cardH))
	if view.browse then
		-- over the login screen it is a dialog: in the middle of the window
		top = math.max(overhang + margin, math.floor((h - cardH) / 2))
	end
	local x = math.floor(w / 2 - cw / 2)
	U.place(card, x, top, cw, cardH)
	local shadow = LunarisUiShadow
	U.place(child('cardShadow'), x - shadow.left, top - shadow.top, cw + shadow.left + shadow.right, cardH + shadow.top + shadow.bottom)
	local sheenIn = step.cardBorder + math.ceil(step.cardRadius / 2)
	U.place(child('sheen'), x + sheenIn, top + sheenIn, cw - 2 * sheenIn, cardH - 2 * sheenIn)
	U.place(child('cornerLeft'), x + P(5), top + cardH - P(5) - step.corner, step.corner, step.corner)
	U.place(child('cornerRight'), x + cw - P(5) - step.corner, top + cardH - P(5) - step.corner, step.corner, step.corner)
	local band = child('band')
	band:setVisible(true)
	band:setText(view.title)
	local bandW = math.min(cw + P(14), w)
	U.place(band, w / 2 - bandW / 2, top - overhang, bandW, step.band)

	local left = x + pad
	local bottom = top + cardH - P(24)
	local cx = math.floor(w / 2)
	local pageIds = { 'heading', 'date', 'intro', 'divider', 'items', 'olderButton', 'pageLabel', 'newerButton', 'continueButton', 'progressLabel', 'progressTrack', 'progressDetail' }
	for _, id in ipairs(pageIds) do
		child(id):setVisible(not stop)
	end
	child('stopText'):setVisible(stop)
	child('exitButton'):setVisible(stop)
	child('downloadsButton'):setVisible(stop)
	destroyRows()

	if stop then
		local text = child('stopText')
		U.setText(text, 'body', step)
		text:setText(table.concat(stopLines, '\n'))
		U.place(text, left, top + headTop, inner, #stopLines * U.lineHeight('body', step))
		-- the two buttons the same width, side by side in the middle
		local bw = math.max(P(150), U.textSize(tr('Open the Downloads Page'), 'button', step).width + P(44))
		local by = bottom - step.button
		U.place(child('exitButton'), cx - P(8) - bw, by, bw, step.button)
		U.place(child('downloadsButton'), cx + P(8), by, bw, step.button)
		return
	end

	-- the page: heading, date, the intro, a short gold line, the items
	local page = view.pages[view.page]
	local y = top + headTop
	local heading = child('heading')
	U.setText(heading, 'heading', step)
	heading:setText(table.concat(page.heading, '\n'))
	local headingH = #page.heading * U.lineHeight('heading', step)
	U.place(heading, left, y, inner, headingH)
	y = y + headingH + P(4)
	local date = child('date')
	U.setText(date, 'date', step)
	date:setText(page.date)
	U.place(date, left, y, inner, U.lineHeight('date', step))
	y = y + U.lineHeight('date', step) + P(14)
	local intro = child('intro')
	U.setText(intro, 'body', step)
	intro:setText(table.concat(page.intro, '\n'))
	local lb = U.lineHeight('body', step)
	U.place(intro, left, y, inner, #page.intro * lb)
	if #page.intro > 0 then
		y = y + #page.intro * lb + P(14)
	end
	U.place(child('divider'), cx - math.floor(inner * 0.35), y, math.floor(inner * 0.7), 1)
	y = y + 1 + P(14)
	-- the rows as one block in the middle: badges in a column, each text beside its badge
	local widest = 0
	for _, row in ipairs(page.rows) do
		widest = math.max(widest, U.widest(row.lines, 'body', step))
	end
	local gap = P(12)
	local blockW = math.min(inner, step.badgeW + gap + widest)
	local blockX = cx - math.floor(blockW / 2)
	-- (the box holds every row, a little more above and below: a row outside it would be pulled back in)
	local rowsH = 0
	for i, row in ipairs(page.rows) do
		rowsH = rowsH + math.max(step.badgeH, #row.lines * lb) + (i < #page.rows and P(9) or 0)
	end
	local box = child('items')
	U.place(box, blockX, y - P(4), blockW, rowsH + P(8))
	for _, row in ipairs(page.rows) do
		local badge = g_ui.createWidget('UIWidget', box)
		badge:setPhantom(true)
		badge:setImageSource('/images/lunaris/ui/badge_' .. row.badge .. '_' .. step.name)
		U.place(badge, blockX, y + math.floor((lb - step.badgeH) / 2), step.badgeW, step.badgeH)
		local text = g_ui.createWidget('UILabel', box)
		text:setPhantom(true)
		text:setTextAlign(AlignTopLeft)
		U.setText(text, 'body', step)
		text:setText(table.concat(row.lines, '\n'))
		U.place(text, blockX + step.badgeW + gap, y, blockW - step.badgeW - gap, #row.lines * lb)
		y = y + math.max(step.badgeH, #row.lines * lb) + P(9)
	end

	-- the controls, from the card's foot up (they stay put while the pages turn)
	local controlsTop
	if view.mode == 'coming' then
		local noteH, labelH = U.lineHeight('note', step), U.lineHeight('label', step)
		local detail, label = child('progressDetail'), child('progressLabel')
		U.setText(detail, 'note', step)
		U.setText(label, 'label', step)
		U.place(detail, left, bottom - noteH, inner, noteH)
		local trackY = bottom - noteH - P(8) - step.track
		U.place(child('progressTrack'), left, trackY, inner, step.track)
		U.place(label, left, trackY - P(8) - labelH, inner, labelH)
		controlsTop = trackY - P(8) - labelH
		child('continueButton'):setVisible(false)
		drawProgress()
	else
		for _, id in ipairs({ 'progressLabel', 'progressTrack', 'progressDetail' }) do
			child(id):setVisible(false)
		end
		local button = child('continueButton')
		button:setVisible(view.onContinue ~= nil)
		U.place(button, cx - P(105), bottom - step.button, P(210), step.button)
		controlsTop = bottom - step.button
	end
	local pagerY = controlsTop - P(12) - step.button
	local older, newer, label = child('olderButton'), child('newerButton'), child('pageLabel')
	for _, widget in ipairs({ older, newer, label }) do
		widget:setVisible(view.several)
	end
	U.setText(label, 'label', step)
	label:setText(string.format('%d of %d', view.page, #view.pages))
	U.place(older, cx - P(50) - P(10) - P(124), pagerY, P(124), step.button)
	U.place(label, cx - P(50), pagerY, P(100), step.button)
	U.place(newer, cx + P(50) + P(10), pagerY, P(124), step.button)
	older:setEnabled(view.page < #view.pages)
	newer:setEnabled(view.page > 1)
end

local function layout()
	if not overlay then
		return
	end
	local w, h = rootWidget:getWidth(), rootWidget:getHeight()
	if w <= 0 or h <= 0 then
		return
	end
	local newStep = U.pickStep(w, h)
	if newStep ~= step then
		applyStep(newStep)
	end
	local ax, ay, aw, ah = U.artRect(w, h)
	U.place(child('art'), ax, ay, aw, ah)
	-- What's New from the login screen: no painting, the screen behind dimmed, its logo stays the only one
	child('art'):setVisible(not view.browse)
	overlay:setBackgroundColor(view.browse and '#05081acc' or '#0b0f24')
	local moonY, moonR = U.moon(w, h)
	if view.mode == 'launch' then
		local logoW, logoH, logoX, logoY = logoOnMoon(w, h, moonY)
		U.place(child('logo'), logoX, logoY, logoW, logoH)
		layoutLaunch(w, h, moonY, moonR, logoY + logoH)
	else
		layoutCard(w, h, moonY, moonR)
	end
end

local function setStatus(pill, status)
	if pill then
		view.pill = pill
	end
	view.status = status or ''
	if overlay and view.mode == 'launch' then
		layout()
	end
end

local function setLine(share)
	view.share = share
	drawLine()
end

-- the download's progress: in the card beside What's Coming, or on the launch line when the update has no notes
local function setProgress(label, share, detail)
	view.progressLabel, view.progressShare, view.progressDetail = label, share, detail
	if view.mode == 'coming' then
		drawProgress()
	else
		view.share = share
		setStatus(nil, detail ~= '' and (label .. '  \183  ' .. detail) or label)
		drawLine()
	end
end

-- the releases after one (newest first); when that one is not in the list, only the newest
local function releasesAfter(releases, id)
	if type(releases) ~= 'table' or #releases == 0 then
		return nil
	end
	local newer = {}
	for _, release in ipairs(releases) do
		if type(release) ~= 'table' then
			return nil
		end
		if id and release.id == id then
			return newer
		end
		newer[#newer + 1] = release
	end
	return { releases[1] }
end

local function showNotes(title, releases, continueFn)
	if not overlay or type(releases) ~= 'table' or #releases == 0 then
		return false
	end
	view.mode = continueFn and 'notes' or 'coming'
	view.title, view.releases, view.page, view.onContinue = title, releases, 1, continueFn
	layout()
	if continueFn then
		child('continueButton'):focus()
	end
	return true
end

local function hideNotes()
	view.mode = 'launch'
	view.onContinue = nil
	if overlay then
		destroyRows()
		layout()
	end
end

-- 3. loading the client under the painting, then into the login screen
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
				if glintEvent then
					removeEvent(glintEvent)
					glintEvent = nil
				end
				if overlay then
					overlay:destroy()
					overlay = nil
				end
			end, 600)
		end
	end)
end

-- What's New once per new version (the signed notes of the installed release: those since the last one seen), then the
-- load
function L.whatsNewThenLoad(payload)
	payload = payload or installedPayload
	local notes = type(payload) == 'table' and payload.notes
	if type(notes) == 'table' and type(notes.current) == 'string' and type(notes.releases) == 'table' then
		local seen = g_settings.getString(SEEN_KEY)
		if seen ~= notes.current then
			local shown = showNotes(tr("What's New"), releasesAfter(notes.releases, seen ~= '' and seen or nil), function()
				g_settings.set(SEEN_KEY, notes.current)
				g_configs.saveSettings()
				L.load()
			end)
			if shown then
				return
			end
		end
	end
	L.load()
end

-- the notes of the installed release, for What's New and the What's New button (nil when none)
function L.installedNotes()
	return type(installedPayload) == 'table' and installedPayload.notes or nil
end

-- 4. the update
local function clearLock()
	if LunarisFS.exists(ROOT .. 'check.lock') then
		LunarisFS.delete(ROOT .. 'check.lock')
	end
end

-- a required update that failed: no playing on old files the server can't work with
local function stopRequired(why)
	warn('a required update failed: ' .. tostring(why))
	clearLock()
	view.mode = 'stop'
	view.title = tr('An Update Is Needed')
	view.stopText = tr('This update is needed to play, and it could not be installed. Download the Lunaris Client again from the Downloads page, then start it.')
	view.onContinue = nil
	if overlay then
		destroyRows()
		layout()
	end
end

-- the update check failed (no answer, or one we cannot trust), or an update came and did not install: the player is
-- told which (owner 2026-10-04: a player must not take it for "no updates", which says nothing and goes on)
local function couldNotUpdate(why, payload, text)
	warn(why)
	clearLock()
	hideNotes()
	view.share = nil
	setStatus(tr('Launching...'), text or tr('Could not check for updates. Playing the installed version.'))
	drawLine()
	scheduleEvent(function()
		L.whatsNewThenLoad(payload)
	end, 1600)
end

local function restart()
	log('restarting into the new version')
	hideNotes()
	setStatus(tr('Restarting...'), tr('The update is in place. Starting the new version.'))
	setLine(1)
	-- the new process waits for this one to end before it reads the settings (lunaris_boot.lua)
	LunarisFS.write(ROOT .. 'restart.lua', 'return ' .. LunarisFS.serialize({ pid = g_platform.getProcessId() }))
	clearLock()
	scheduleEvent(function()
		-- a restart is a normal close: no "did not close normally" question at the next start (security review, 2026-10-04)
		LunarisFS.endSession()
		g_platform.spawnProcess(LunarisFS.work .. 'LunarisClient.exe', {})
		g_app.exit()
	end, 400)
end

local function update(feed, check, installed)
	local payload = check.payload
	log(string.format('update to serial %s (%s)', tostring(payload.serial), tostring(payload.label)))
	-- What's Coming: the new release's notes (those after the installed one) beside the progress
	local notes = type(payload.notes) == 'table' and payload.notes.releases
	local installedNotes = installed and type(installed.payload) == 'table' and installed.payload.notes
	local after = releasesAfter(notes, type(installedNotes) == 'table' and installedNotes.current or nil)
	if not showNotes(tr("What's Coming"), after, nil) then
		setStatus(tr('Updating...'), '')
	end
	setProgress(tr('Updating the Lunaris Client'), 0, tr('Checking what changed...'))
	local function fail(why)
		if payload.required then
			stopRequired(why)
		else
			couldNotUpdate('the update did not install: ' .. tostring(why), installed and installed.payload,
				tr('The update could not be installed. Playing the installed version.'))
		end
	end
	LunarisFeed.plan(feed, check, installed, 10, function(plan, why)
		if not plan then
			fail(why)
			return
		end
		log(string.format('%d files to download (%s), %d to drop, %d kept', #plan.downloads, megabytes(plan.bytes), #plan.drops, plan.kept))
		LunarisFeed.download(feed, plan, function(done, total, speed)
			if not overlay then
				return
			end
			local share = total > 0 and done / total or 1
			-- (\183 is the middle dot in the client's Latin-1)
			local detail = string.format('%d%%  \183  %s of %s', math.floor(share * 100), megabytes(done), megabytes(total))
			if speed and speed > 0 then
				detail = detail .. '  \183  ' .. megabytes(speed) .. '/s'
			end
			setProgress(tr('Updating the Lunaris Client'), share, detail)
		end, function(ok, err)
			if not ok then
				LunarisFeed.cleanStaging(plan)
				fail(err)
				return
			end
			setProgress(tr('Updating the Lunaris Client'), 1, tr('Installing the update...'))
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

-- the update feed's address, read as IXWebSocket reads it (client chat 3, 2026-10-07; lesson L44's sweep): the scheme in
-- any case, the authority up to the first '/' or '?', and no user part ("http://127.0.0.1:80@other.host/" goes to
-- other.host). 'https', 'local' (plain http to this computer's own address: 127.0.0.1 or [::1], never a name, which the
-- hosts file can point elsewhere), or nil (deploy/ltc/feasibility/update_feed_address_test.lua)
local function feedKind(url)
	local scheme, authority = tostring(url or ''):match('^(%a[%w+.-]*)://([^/?]*)')
	if not scheme or authority == '' or authority:find('[@\\%s]') then
		return nil
	end
	scheme = scheme:lower()
	if scheme == 'https' then
		return 'https'
	end
	local host = authority:gsub(':%d+$', '')
	if scheme == 'http' and (host == '127.0.0.1' or host == '[::1]') then
		return 'local'
	end
	return nil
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
	local kind = feedKind(feed)
	if not (kind == 'https' or (kind == 'local' and channel == 'test')) then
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
		-- map files this client's signed list doesn't name go before anything draws the map (client chat 3, 2026-10-07:
		-- an older copy's, left by a zip unpacked over its folder; after check.lock, so a start that stopped here skips it)
		local ok, dropped = pcall(LunarisFeed.dropUnlistedMapFiles, installed)
		if not ok then
			warn('the map files could not be checked: ' .. tostring(dropped))
		elseif dropped > 0 then
			log(string.format('%d map file(s) no signed list of this client names were removed (an older copy left them)', dropped))
		end
	else
		log('no baseline (' .. tostring(why) .. '): every file is compared by its SHA-256')
	end
	local answered = false
	local checkOperation = nil
	local watchdog = scheduleEvent(function()
		if not answered then
			answered = true
			-- (the request goes too: a quiet one would hold the login's requests behind it)
			if checkOperation then
				pcall(HTTP.cancel, checkOperation)
			end
			couldNotUpdate('no answer from the update feed within ' .. (CHECK_SECONDS + 1) .. ' seconds', installedPayload)
		end
	end, (CHECK_SECONDS + 1) * 1000)
	checkOperation = LunarisFeed.check(feed, channel, trusted, installed, CHECK_SECONDS, function(result)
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

local function turnPage(delta)
	local target = view.page + delta
	if view.pages and target >= 1 and target <= #view.pages then
		view.page = target
		layout()
	end
end

local function openOverlay()
	overlay = g_ui.displayUI('launch')
	connect(rootWidget, { onGeometryChange = layout })
	-- the arrows in the client's Latin-1 (\171 and \187)
	child('olderButton'):setText('\171 ' .. tr('Older'))
	child('newerButton'):setText(tr('Newer') .. ' \187')
	child('olderButton').onClick = function()
		turnPage(1)
	end
	child('newerButton').onClick = function()
		turnPage(-1)
	end
	child('continueButton').onClick = function()
		if view.onContinue then
			local fn = view.onContinue
			view.onContinue = nil
			fn()
		end
	end
	child('downloadsButton').onClick = function()
		g_platform.openUrl(Services.downloads or Services.websites or '')
	end
	child('exitButton').onClick = function()
		LunarisFS.endSession()
		g_app.exit()
	end
	-- Enter is Continue too (and Escape closes What's New opened from the login screen). On the key's PRESS, the down only
	-- taken: a key comes as a down and then a press, and closing on the down left the press to the screen below (the
	-- character list's Enter logged in; the client chat's review, 2026-10-06). A held key's repeats do nothing
	local function continueKey(keyCode)
		return (keyCode == KeyEnter or (keyCode == KeyEscape and view.browse)) and view.onContinue and child('continueButton'):isVisible()
	end
	overlay.onKeyDown = function(_, keyCode)
		return continueKey(keyCode) and true or false
	end
	overlay.onKeyPress = function(_, keyCode, keyboardModifiers, autoRepeatTicks)
		if not continueKey(keyCode) then
			return false
		end
		if (tonumber(autoRepeatTicks) or 0) == 0 then
			child('continueButton').onClick()
		end
		return true
	end
	overlay:focus()
end

local function startOverlay()
	-- the fonts and styles the screen uses (OTClient loads them later, with the client module; loaded here once, the
	-- client module finds them in)
	g_modules.ensureModuleLoaded('client_styles')
	openOverlay()
	view.mode, view.pill, view.status = 'launch', tr('Launching...'), ''
	layout()
end

-- What's New from the login screen's button: the installed release's notes, newest first, over the dimmed screen, with
-- Close (false when this version has no notes)
function L.showWhatsNew()
	local notes = L.installedNotes()
	if overlay or type(notes) ~= 'table' or type(notes.releases) ~= 'table' or #notes.releases == 0 then
		return false
	end
	openOverlay()
	view.browse = true
	child('continueButton'):setText(tr('Close'))
	local shown = showNotes(tr("What's New"), notes.releases, function()
		view.browse = false
		if overlay then
			disconnect(rootWidget, { onGeometryChange = layout })
			destroyRows()
			overlay:destroy()
			overlay = nil
		end
	end)
	if not shown and overlay then
		view.browse = false
		disconnect(rootWidget, { onGeometryChange = layout })
		overlay:destroy()
		overlay = nil
	end
	return shown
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
	-- the client closes normally (also from the launch screen, before the problem-report module ever loaded: it ends
	-- the session too when it did load)
	pcall(LunarisFS.endSession)
	disconnect(rootWidget, { onGeometryChange = layout })
	if glintEvent then
		removeEvent(glintEvent)
		glintEvent = nil
	end
	U.terminate()
	if overlay then
		overlay:destroy()
		overlay = nil
	end
end
