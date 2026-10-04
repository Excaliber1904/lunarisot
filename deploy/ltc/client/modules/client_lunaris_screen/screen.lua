-- LunarisOT's login screen (client launch chat, 2026-10-04; owner D68 "Build as pictured": the website's gold frames,
-- Marcellus SC titles, navy cards, gold buttons; and "readable ... fits well with the background ... symmetrical").
-- OTClient's own login modules stay the logic: client_entergame logs in (its window stays hidden: our Sign In card
-- hands it the e-mail, the password and "Remember Me on This Device", then calls EnterGame.doLogin), client_bottommenu
-- and client_topmenu fetch the events, the news, the boosted creature and boss and the players online (their panels stay
-- hidden on this screen: our cards show the same data), client_background draws the painting and the embers. Every
-- place and size comes from the window's size: one of four size steps (modules/client_launch/ui.lua), everything
-- mirrored about the middle, which is the painting's moon.

LunarisScreen = {}
local S = LunarisScreen
local U = LunarisUi

local screen
local step
local shown = false
local entries = {}
local entryIndex = 0
local calendar = nil
local boosted = nil
local playersOnline = nil
local wrapped = {}

-- the login painting (data/images/background.png, 2560 x 1440) and its moon, measured on the picture: the same place
-- as the launch painting's, so the logo stays put from one screen to the next
local MOON_Y, MOON_R = 368, 306

local function child(id)
	return screen and screen:recursiveGetChildById(id)
end
local function P(value)
	return U.px(step, value)
end
local function enterGameWindow()
	return rootWidget:getChildById('enterGame')
end

-- the parts drawn per size step and their styles (data/styles/42-lunaris-ui.otui)
local STYLED = {
	signCard = 'LunarisUiCard', eventsCard = 'LunarisUiCard', newsCard = 'LunarisUiCard', boostedCard = 'LunarisUiCard',
	signBand = 'LunarisUiBand', eventsBand = 'LunarisUiBand', newsBand = 'LunarisUiBand', boostedBand = 'LunarisUiBand',
	emailField = 'LunarisUiField', passwordField = 'LunarisUiField', rememberBox = 'LunarisUiCheck',
	loginButton = 'LunarisUiGoldButton', createButton = 'LunarisUiNavyButton', exitButton = 'LunarisUiNavyButton',
	optionsButton = 'LunarisUiIconButton', soundButton = 'LunarisUiIconButton', whatsNewButton = 'LunarisUiIconButton',
	guidesButton = 'LunarisUiIconButton', websiteButton = 'LunarisUiIconButton', discordButton = 'LunarisUiIconButton',
	bar = 'LunarisUiBar',
}
local CARDS = { 'sign', 'events', 'news', 'boosted' }
local ICONS = { optionsButton = 'options', whatsNewButton = 'whatsnew', guidesButton = 'guides', websiteButton = 'website', discordButton = 'discord' }

local function soundOn()
	local options = modules.client_options
	return not (options and options.getOption and options.getOption('enableAudio') == false)
end

-- a button's icon at this step's size, in the middle of a square button or at the left of a wider one (OTClient keeps
-- the crop of the first icon a widget had, which cut the larger steps' icons, and a set size drops the centring: the
-- place is set each time)
function S.setIcon(widget, name)
	widget:setIcon('/images/lunaris/ui/icon_' .. name .. '_' .. step.name)
	widget:setIconClip({ x = 0, y = 0, width = step.icon, height = step.icon })
	local b, i = step.button, step.icon
	local x = widget:getId() == 'exitButton' and P(14) or math.floor((b - i) / 2)
	widget:setIconRect({ x = x, y = math.floor((b - i) / 2), width = i, height = i })
end

local function applyStep(newStep)
	step = newStep
	for id, style in pairs(STYLED) do
		local widget = child(id)
		if widget then
			widget:setStyle(style .. step.name)
		end
	end
	child('passwordField'):setTextHidden(true)
	for _, name in ipairs(CARDS) do
		child(name .. 'CornerLeft'):setImageSource('/images/lunaris/ui/corner_' .. step.name .. '_l')
		child(name .. 'CornerRight'):setImageSource('/images/lunaris/ui/corner_' .. step.name .. '_r')
	end
	for id, icon in pairs(ICONS) do
		S.setIcon(child(id), icon)
	end
	S.setIcon(child('soundButton'), soundOn() and 'sound' or 'mute')
	S.setIcon(child('exitButton'), 'exit')
	child('onlineDot'):setImageSource('/images/lunaris/ui/dot_' .. step.name)
	for _, kind in ipairs({ 'emailLabel', 'passwordLabel' }) do
		U.setText(child(kind), 'label', step)
	end
	local forgot = child('forgotLink')
	forgot:setTTFFont('lato-bold', P(13))
	forgot:setColor('#f0d68a')
	U.setText(child('newHereLabel'), 'note', step)
	for _, id in ipairs({ 'activeHeading', 'nextHeading' }) do
		local heading = child(id)
		heading:setTTFFont('marcellus-sc', P(16))
		heading:setColor('#f0d68a')
	end
	U.setText(child('onlineLabel'), 'button', step)
end

-- a framed card: its shadow, its sheen, its corner marks, and its title band over its top edge (the band and the
-- shadow are the screen's: OTClient pulls a part that sticks out of its parent back inside)
local function placeCard(name, x, y, w, h)
	local overhang = P(12)
	local shadow = LunarisUiShadow
	U.place(child(name .. 'Shadow'), x - shadow.left, y - shadow.top, w + shadow.left + shadow.right, h + shadow.top + shadow.bottom)
	U.place(child(name .. 'Card'), x, y, w, h)
	local sheenIn = step.cardBorder + math.ceil(step.cardRadius / 2)
	U.place(child(name .. 'Sheen'), x + sheenIn, y + sheenIn, w - 2 * sheenIn, h - 2 * sheenIn)
	U.place(child(name .. 'CornerLeft'), x + P(5), y + h - P(5) - step.corner, step.corner, step.corner)
	U.place(child(name .. 'CornerRight'), x + w - P(5) - step.corner, y + h - P(5) - step.corner, step.corner, step.corner)
	local bandW = w + P(14)
	U.place(child(name .. 'Band'), x + w / 2 - bandW / 2, y - overhang, bandW, step.band)
end

-- where a card's words start below its top edge (under its band)
local function contentTop()
	return step.band - P(12) + P(16)
end

-- 1. the cards' words
local DAYS = { 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat' }
local MONTHS = { 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec' }
local function day(time)
	local t = os.date('*t', time)
	return string.format('%s %d %s', DAYS[t.wday], t.day, MONTHS[t.month])
end
local function dayAndTime(time)
	local t = os.date('*t', time)
	if t.hour == 0 and t.min == 0 then
		return day(time)
	end
	return string.format('%s, %02d:%02d', day(time), t.hour, t.min)
end

-- "Active": the events running now; "Next": the next one (or those starting the same day)
local function eventLines()
	local now = os.time()
	local active, upcoming = {}, {}
	for _, info in ipairs(type(calendar) == 'table' and calendar or {}) do
		local start, finish = tonumber(info.startdate), tonumber(info.enddate)
		if start and finish and info.name then
			if start <= now and now < finish then
				active[#active + 1] = { name = U.latin1(info.name), finish = finish }
			elseif start > now then
				upcoming[#upcoming + 1] = { name = U.latin1(info.name), start = start }
			end
		end
	end
	table.sort(active, function(a, b) return a.finish < b.finish end)
	table.sort(upcoming, function(a, b) return a.start < b.start end)
	local activeLines, nextLines = {}, {}
	for i = 1, math.min(2, #active) do
		activeLines[#activeLines + 1] = active[i].name .. ' \183 ' .. tr('until') .. ' ' .. day(active[i].finish - 1)
	end
	if #upcoming > 0 then
		local first = os.date('%Y%j', upcoming[1].start)
		for i = 1, #upcoming do
			if os.date('%Y%j', upcoming[i].start) ~= first or #nextLines == 2 then
				break
			end
			nextLines[#nextLines + 1] = upcoming[i].name .. ' \183 ' .. dayAndTime(upcoming[i].start)
		end
	end
	return activeLines, nextLines
end

-- the news (newest first), or a hint when there is no news
local function newsEntry()
	for _, entry in ipairs(entries) do
		if entry.headline then
			return entry
		end
	end
	if #entries > 0 then
		return entries[(entryIndex - 1) % #entries + 1]
	end
end

-- the words of a card's text block: each of its lines wrapped for its width
local function block(widget, kind, text, width)
	U.setText(widget, kind, step)
	local lines = {}
	for line in (text .. '\n'):gmatch('([^\n]*)\n') do
		if line ~= '' then
			for _, wrapped in ipairs(U.wrap(line, width, kind, step)) do
				lines[#lines + 1] = wrapped
			end
		end
	end
	widget:setText(table.concat(lines, '\n'))
	return #lines * U.lineHeight(kind, step)
end

-- 2. the layout
local function layout()
	if not screen or not shown then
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
	local cx = math.floor(w / 2)

	-- the bar along the foot of the window: four square buttons on the left, two and Exit (as wide as two) on the right
	local barH = step.bar
	local bar = child('bar')
	U.place(bar, 0, h - barH, w, barH)
	local b = step.button
	local gap = P(10)
	local edge = P(22)
	local by = h - barH + math.floor((barH - b) / 2) + 1
	local left = { 'optionsButton', 'soundButton', 'whatsNewButton', 'guidesButton' }
	for i, id in ipairs(left) do
		U.place(child(id), edge + (i - 1) * (b + gap), by, b, b)
	end
	-- (Exit is as wide as two buttons; without a Discord invite, as wide as three, so the groups still mirror)
	local discord = (Services.discord or '') ~= ''
	local exitW = discord and (2 * b + gap) or (3 * b + 2 * gap)
	U.place(child('exitButton'), w - edge - exitW, by, exitW, b)
	child('exitButton'):setTextOffset({ x = math.floor(step.icon / 2) + P(4), y = 0 })
	child('discordButton'):setVisible(discord)
	U.place(child('discordButton'), w - edge - exitW - gap - b, by, b, b)
	U.place(child('websiteButton'), w - edge - exitW - (discord and 2 or 1) * (gap + b), by, b, b)
	-- the players online in the middle, the dot before the words
	local online = child('onlineLabel')
	online:setText(playersOnline and (playersOnline == 1 and tr('1 Player Online') or (tostring(playersOnline) .. ' ' .. tr('Players Online'))) or tr('Players Online'))
	local textW = U.textSize(online:getText(), 'button', step).width
	local dotW = step.dot
	local lineH = U.lineHeight('button', step)
	local groupW = dotW + P(6) + textW
	local gx = cx - math.floor(groupW / 2)
	U.place(child('onlineDot'), gx, h - barH + math.floor((barH - dotW) / 2) + 1, dotW, dotW)
	child('onlineDot'):setOpacity(playersOnline and 1 or 0.35)
	U.place(online, gx + dotW + P(6), h - barH + math.floor((barH - lineH) / 2) + 1, textW + 2, lineH)

	-- the two columns, mirrored: as wide as fits beside the logo, the same margin from each side
	local colW = P(340)
	local margin = math.max(P(24), math.min(P(80), math.floor((w - 2 * colW) * 0.12)))
	local moonY, moonR = U.moon(w, h, MOON_Y, MOON_R)
	local logoW = math.floor(math.min(moonR * 2 * 1.35, w - 2 * (margin + colW) - 2 * P(16)))
	if logoW < P(300) then
		-- a narrow window: narrower columns, so the logo keeps its size
		colW = math.max(P(270), math.floor((w - P(300) - 2 * P(16)) / 2) - margin)
		logoW = math.floor(math.min(moonR * 2 * 1.35, w - 2 * (margin + colW) - 2 * P(16)))
	end
	local logoH = math.floor(logoW * 300 / 1080)
	U.place(child('logo'), cx - math.floor(logoW / 2), math.floor(moonY - logoH / 2), logoW, logoH)

	local inner = colW - 2 * P(24)
	local top0 = contentTop()
	local overhang = P(12)
	local gapCards = P(18) + overhang

	-- the right column: Events, Latest News, Boosted Today, each as tall as its words
	local lh, lb, ln = P(16) + P(4), U.lineHeight('body', step), U.lineHeight('note', step)
	local activeLines, nextLines = eventLines()
	local eventsH
	if #activeLines == 0 and #nextLines == 0 then
		activeLines = { tr('No events planned right now.') }
	end
	local activeText = table.concat(activeLines, '\n')
	local nextText = table.concat(nextLines, '\n')
	local news = newsEntry()
	local newsTitle, newsText, newsUrl
	if news and news.headline then
		newsTitle = day(tonumber(news.date) or os.time()) .. ' \183 ' .. U.latin1(news.headline)
		newsText = news.url and tr('Click to read it on the website.') or ''
		newsUrl = news.url
	elseif news then
		newsTitle = U.latin1(news.title or '')
		newsText = U.latin1(news.text or '')
	else
		newsTitle, newsText = tr('No news yet.'), ''
	end
	child('newsBand'):setText(news and not news.headline and tr('Did You Know?') or tr('Latest News'))
	local creatureSize = P(64)

	-- measure the words, then the cards' heights
	local activeH = block(child('activeText'), 'body', activeText, inner)
	local nextH = block(child('nextText'), 'body', nextText, inner)
	local hasNext = nextH > 0
	local hasActive = #activeLines > 0 and activeLines[1] ~= tr('No events planned right now.')
	local nextGap = activeH > 0 and P(10) or 0
	eventsH = top0 + (hasActive and (lh + activeH) or activeH) + (hasNext and (nextGap + lh + nextH) or 0) + P(22)
	local newsTitleH = block(child('newsTitle'), 'body', newsTitle, inner)
	local newsTextH = block(child('newsText'), 'note', newsText, inner)
	child('newsTitle'):setColor(news and news.headline and '#f0d68a' or '#dfe4f6')
	local newsH = top0 + newsTitleH + (newsTextH > 0 and (P(6) + newsTextH) or 0) + P(22)
	local nameW = math.floor((inner - P(12)) / 2)
	local creatureNameH = block(child('boostedCreatureName'), 'note', boosted and boosted.creature or '', nameW)
	local bossNameH = block(child('boostedBossName'), 'note', boosted and boosted.boss or '', nameW)
	local namesH = math.max(creatureNameH, bossNameH, ln)
	local boostedH = top0 + creatureSize + P(6) + namesH + P(18)

	local columnH = eventsH + gapCards + newsH + gapCards + boostedH
	local bottom = h - barH - P(26)
	local top = math.max(overhang + P(8), math.min(math.floor(h * 0.30), bottom - columnH))
	local rightX = w - margin - colW
	local y = top
	placeCard('events', rightX, y, colW, eventsH)
	local ey = y + top0
	child('activeHeading'):setVisible(hasActive)
	if hasActive then
		U.place(child('activeHeading'), rightX + P(24), ey, inner, lh)
		ey = ey + lh
	end
	U.place(child('activeText'), rightX + P(24), ey, inner, activeH)
	ey = ey + activeH
	child('nextHeading'):setVisible(hasNext)
	child('nextText'):setVisible(hasNext)
	if hasNext then
		ey = ey + nextGap
		U.place(child('nextHeading'), rightX + P(24), ey, inner, lh)
		U.place(child('nextText'), rightX + P(24), ey + lh, inner, nextH)
	end
	y = y + eventsH + gapCards
	placeCard('news', rightX, y, colW, newsH)
	U.place(child('newsTitle'), rightX + P(24), y + top0, inner, newsTitleH)
	U.place(child('newsText'), rightX + P(24), y + top0 + newsTitleH + P(6), inner, newsTextH)
	child('newsCard').lunarisUrl = newsUrl
	y = y + newsH + gapCards
	placeCard('boosted', rightX, y, colW, boostedH)
	local colLeft = rightX + P(24)
	local half = math.floor(inner / 2)
	for i, id in ipairs({ 'boostedCreature', 'boostedBoss' }) do
		local x0 = colLeft + (i - 1) * half
		local creature = child(id)
		creature:setVisible(boosted ~= nil)
		U.place(creature, x0 + math.floor((half - creatureSize) / 2), y + top0, creatureSize, creatureSize)
		-- the outfit drawn as big as its box at every step
		creature:setCreatureSize(creatureSize)
		local name = child(id .. 'Name')
		U.place(name, x0 + math.floor((half - nameW) / 2), y + top0 + creatureSize + P(6), nameW, namesH)
	end

	-- the left column: Sign In, the same top and foot as the right column; the form in the middle of the room above a
	-- new player's way in
	local leftX = margin
	local signH = columnH
	placeCard('sign', leftX, top, colW, signH)
	local labelH = U.lineHeight('label', step)
	local check = child('rememberBox')
	local forgotH = U.lineHeight('label', step) + P(6)
	local noteH = U.lineHeight('note', step)
	local formH = 2 * (labelH + P(4) + b) + P(12) + P(14) + check:getHeight() + P(16) + b + P(10) + forgotH
	local createY = top + signH - P(24) - b
	local dividerY = createY - P(8) - noteH - P(14)
	local room = dividerY - P(14) - (top + top0)
	local sx, sy = leftX + P(24), top + top0 + math.max(0, math.floor((room - formH) / 2))
	U.place(child('emailLabel'), sx, sy, inner, labelH)
	sy = sy + labelH + P(4)
	U.place(child('emailField'), sx, sy, inner, b)
	sy = sy + b + P(12)
	U.place(child('passwordLabel'), sx, sy, inner, labelH)
	sy = sy + labelH + P(4)
	U.place(child('passwordField'), sx, sy, inner, b)
	local hint = child('passwordHint')
	U.setText(hint, 'note', step)
	hint:setColor('#8f97bd')
	local hintH = U.lineHeight('note', step)
	U.place(hint, sx + P(10), sy + math.floor((b - hintH) / 2), inner - P(20), hintH)
	sy = sy + b + P(14)
	U.place(check, sx, sy, inner, check:getHeight())
	sy = sy + check:getHeight() + P(16)
	U.place(child('loginButton'), sx, sy, inner, b)
	sy = sy + b + P(10)
	U.place(child('forgotLink'), sx, sy, inner, forgotH)
	-- a new player's way in, at the card's foot
	U.place(child('createButton'), sx, createY, inner, b)
	U.place(child('newHereLabel'), sx, createY - P(8) - noteH, inner, noteH)
	U.place(child('signDivider'), leftX + math.floor(colW * 0.2), dividerY, math.floor(colW * 0.6), 1)
	local roomForCreate = dividerY - (sy + forgotH + P(8))
	for _, id in ipairs({ 'createButton', 'newHereLabel', 'signDivider' }) do
		child(id):setVisible(roomForCreate >= 0)
	end
end

-- 3. the Sign In card drives client_entergame's (hidden) window
local syncing = false
local remembered = false

-- "Remembered on this device" inside the empty password field
local function updatePasswordHint()
	local hint = child('passwordHint')
	if hint then
		hint:setVisible(remembered and child('passwordField'):getText() == '')
	end
end

local function syncFromEnterGame()
	local window = enterGameWindow()
	if not window or not screen then
		return
	end
	syncing = true
	child('emailField'):setText(window:getChildById('accountNameTextEdit'):getText())
	child('passwordField'):setText('')
	child('rememberBox'):setChecked(window:getChildById('rememberEmailBox'):isChecked())
	remembered = EnterGame and EnterGame.hasRememberedDevice and EnterGame.hasRememberedDevice() or false
	updatePasswordHint()
	syncing = false
end

function S.login()
	local window = enterGameWindow()
	if not window or not EnterGame or not EnterGame.doLogin then
		return
	end
	window:getChildById('accountNameTextEdit'):setText(child('emailField'):getText())
	window:getChildById('accountPasswordTextEdit'):setText(child('passwordField'):getText())
	local remember = window:getChildById('rememberEmailBox')
	if remember:isChecked() ~= child('rememberBox'):isChecked() then
		remember:setChecked(child('rememberBox'):isChecked())
	end
	child('passwordField'):setText('')
	EnterGame.doLogin()
end

-- the screen shows while client_entergame's window would: its window and the old panels stay hidden
function S.show()
	if not screen then
		return
	end
	local window = enterGameWindow()
	if window and window:isVisible() then
		window:hide()
	end
	S.hideOldPanels()
	if not shown then
		shown = true
		screen:show()
		syncFromEnterGame()
		layout()
		local email = child('emailField')
		if email:getText() == '' then
			email:focus()
		else
			child('passwordField'):focus()
		end
	end
end

function S.hide()
	shown = false
	if screen then
		screen:hide()
	end
end

function S.hideOldPanels()
	-- (the two bars are locals of their modules: found by their ids)
	for _, id in ipairs({ 'topMenu', 'bottomMenu' }) do
		local panel = rootWidget:getChildById(id)
		if panel and panel:isVisible() then
			panel:hide()
		end
	end
	local version = rootWidget:recursiveGetChildById('clientVersionLabel')
	if version then
		version:hide()
	end
end

-- 4. the data the old panels fetch, shown in our cards
local function wrap(tbl, name, after)
	if type(tbl) ~= 'table' or type(tbl[name]) ~= 'function' then
		return
	end
	local original = tbl[name]
	wrapped[#wrapped + 1] = { tbl, name, original }
	tbl[name] = function(...)
		local result = original(...)
		local ok, err = pcall(after, ...)
		if not ok then
			g_logger.warning('[screen] ' .. name .. ': ' .. tostring(err))
		end
		return result
	end
end

local function titleCase(text)
	return (tostring(text or ''):gsub("(%a)([%w']*)", function(first, rest) return first:upper() .. rest end))
end

local function setBoosted(data)
	if type(data) ~= 'table' or not g_things.getRaceData then
		return
	end
	local found = {}
	for key, id in pairs({ creature = data.creatureraceid or data.raceid, boss = data.bossraceid }) do
		local race = id and g_things.getRaceData(id)
		if race and race.raceId and race.raceId ~= 0 then
			found[key] = race
		end
	end
	if not found.creature and not found.boss then
		return
	end
	boosted = { creature = found.creature and titleCase(found.creature.name) or '', boss = found.boss and titleCase(found.boss.name) or '' }
	for key, id in pairs({ creature = 'boostedCreature', boss = 'boostedBoss' }) do
		local widget = child(id)
		if found[key] then
			widget:setOutfit(found[key].outfit)
			local creature = widget:getCreature()
			if creature then
				creature:setStaticWalking(1000)
			end
			widget:setTooltip(key == 'creature' and tr('Boosted creature: more experience and loot, faster respawn') or tr('Boosted boss: more loot, and each kill counts more for your Bosstiary'))
		end
	end
	layout()
end

local function onPlayersOnline(value)
	playersOnline = tonumber(value)
	layout()
end

local function onCalendar(data)
	calendar = data
	layout()
end

local function onEntry()
	local bottom = modules.client_bottommenu
	if bottom and bottom.getLunarisEntries then
		entries = bottom.getLunarisEntries() or {}
		entryIndex = entryIndex + 1
		layout()
	end
end

-- 5. setup
function S.init()
	screen = g_ui.displayUI('screen')
	screen:hide()
	-- the bar's buttons
	child('optionsButton').onClick = function()
		if modules.client_options and modules.client_options.toggle then
			modules.client_options.toggle()
		end
	end
	child('soundButton').onClick = function()
		if modules.client_options and modules.client_options.toggleOption then
			modules.client_options.toggleOption('enableAudio')
		end
		S.setIcon(child('soundButton'), soundOn() and 'sound' or 'mute')
	end
	child('whatsNewButton').onClick = function()
		if LunarisLaunch and LunarisLaunch.showWhatsNew then
			LunarisLaunch.showWhatsNew()
		end
	end
	child('guidesButton').onClick = function() g_platform.openUrl(Services.guides or Services.website or '') end
	child('websiteButton').onClick = function() g_platform.openUrl(Services.website or '') end
	child('discordButton').onClick = function() g_platform.openUrl(Services.discord or '') end
	child('exitButton').onClick = function() g_app.exit() end
	-- the cards
	child('loginButton').onClick = S.login
	child('createButton').onClick = function() g_platform.openUrl(Services.createAccount or Services.website or '') end
	local forgot = child('forgotLink')
	forgot.onClick = function() g_platform.openUrl(Services.lostAccount or Services.websites or '') end
	forgot.onHoverChange = function(widget, hovered) widget:setColor(hovered and '#fff3c4' or '#f0d68a') end
	child('newsCard').onClick = function(widget)
		if widget.lunarisUrl then
			g_platform.openUrl(widget.lunarisUrl)
		end
	end
	child('eventsCard').onClick = function() g_platform.openUrl(Services.events or Services.website or '') end
	child('rememberBox').onCheckChange = function(widget, checked)
		if syncing then
			return
		end
		-- unticked: this computer forgets the e-mail and the sign-in key at once (client_entergame's own box does it)
		local window = enterGameWindow()
		local box = window and window:getChildById('rememberEmailBox')
		if box and box:isChecked() ~= checked then
			box:setChecked(checked)
		end
		if not checked then
			remembered = false
			updatePasswordHint()
		end
	end
	child('passwordField').onTextChange = updatePasswordHint
	-- Enter logs in; Tab goes from the e-mail to the password and back
	for _, id in ipairs({ 'emailField', 'passwordField' }) do
		child(id).onKeyPress = function(widget, keyCode)
			if keyCode == KeyEnter then
				S.login()
				return true
			elseif keyCode == KeyTab then
				child(id == 'emailField' and 'passwordField' or 'emailField'):focus()
				return true
			end
			return false
		end
	end

	-- client_entergame's window: whenever it would show, this screen shows instead
	local window = enterGameWindow()
	if window then
		connect(window, { onVisibilityChange = function(widget, visible)
			if visible then
				S.show()
			end
		end })
	end
	wrap(EnterGame, 'hide', function() S.hide() end)
	wrap(EnterGame, 'showPanels', function() if shown then S.hideOldPanels() end end)
	wrap(modules.client_topmenu, 'setPlayersOnline', onPlayersOnline)
	wrap(modules.client_bottommenu, 'setEventsSchedulerCalender', onCalendar)
	wrap(modules.client_bottommenu, 'setBoostedCreatureAndBoss', setBoosted)
	wrap(modules.client_bottommenu, 'showLunarisEntry', onEntry)
	connect(rootWidget, { onGeometryChange = layout })
	connect(g_game, { onGameStart = S.hide })
	if window and window:isVisible() then
		S.show()
	end
end

function S.terminate()
	disconnect(rootWidget, { onGeometryChange = layout })
	disconnect(g_game, { onGameStart = S.hide })
	for i = #wrapped, 1, -1 do
		local w = wrapped[i]
		w[1][w[2]] = w[3]
	end
	wrapped = {}
	if screen then
		screen:destroy()
		screen = nil
	end
	shown = false
end
