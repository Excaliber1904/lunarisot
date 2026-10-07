-- LunarisOT's login screen and character list (client launch chat, 2026-10-04; owner D68 "Build as pictured": the
-- website's gold frames, Marcellus SC titles, navy cards, gold buttons; and "readable ... fits well with the background
-- ... symmetrical"). OTClient's own login modules stay the logic:
-- - client_entergame logs in: its window stays hidden, our Sign In card hands it the e-mail, the password and
--   "Remember Me on This Device", then calls EnterGame.doLogin;
-- - its character list chooses and enters: its window stays hidden, our list focuses the chosen character in it, then
--   calls CharacterList.doLogin (the waiting list, the errors and the reconnect stay its own);
-- - client_bottommenu and client_topmenu fetch the events, the news, the boosted creature and boss and the players
--   online: their panels stay hidden here, our cards hear of the data through their functions;
-- - client_background draws the painting and the embers.
-- Every place and size comes from the window's size: one of four size steps (modules/client_launch/ui.lua), the two
-- columns mirrored about the middle, which is the painting's moon.

LunarisScreen = {}
local S = LunarisScreen
local U = LunarisUi

-- the two screens, each its own root (screen.otui, characters.otui), and the size step each is drawn at
local roots = {}
local styledAt = {}
local shown = { login = false, chars = false }
local step

local entries = {}
local entryIndex = 0
-- every post the login server sent, newest first (client_bottommenu's getLunarisNews): the character list's news card
local posts = {}
local calendar = nil
local boosted = nil
local playersOnline = nil
local wrapped = {}

-- the login painting (data/images/background.png, 2560 x 1440) and its moon, measured on the picture: the same place
-- as the launch painting's, so the logo stays put from one screen to the next
local MOON_Y, MOON_R = 368, 306

local function find(which, id)
	local root = roots[which]
	return root and root:recursiveGetChildById(id)
end
local function child(id)
	return find('login', id)
end
local function P(value)
	return U.px(step, value)
end
local function enterGameWindow()
	return rootWidget:getChildById('enterGame')
end
local function charactersWindow()
	return rootWidget:getChildById('charactersWindow')
end

-- 0. the keyboard (client chat, 2026-10-05: no key ever reached these screens, deploy/CLIENT-DEEP-DIVE.md part A).
-- OTClient sends each key from the root down a chain of focused parts, one per level, and only into visible ones: a
-- field gets keys only while it and every part above it is focused in its parent. These screens stand in for
-- client_entergame's two windows, which OTClient still focuses right after our hook hid them (EnterGame.show and
-- CharacterList.show: show, raise, focus); a hidden window held the keyboard and every key was lost. So our screens
-- take the focus (the whole chain, each time one shows), client_entergame's windows never do, and on each screen only
-- the parts that read keys can be focused: a click on a card, a picture, a button or the bar leaves the keys where
-- they were.
local function focusChain(widget)
	local w = widget
	while w and w:getParent() do
		w:focus()
		w = w:getParent()
	end
end

-- every part of a screen stops taking the focus, except the parts named and the ones they sit in
local function keysOnly(root, ids)
	local keep = {}
	for _, id in ipairs(ids) do
		local w = root:recursiveGetChildById(id)
		while w and w:getId() ~= root:getId() do
			keep[w:getId()] = true
			w = w:getParent()
		end
	end
	local function walk(widget)
		for _, c in ipairs(widget:getChildren()) do
			if not keep[c:getId()] then
				c:setFocusable(false)
			end
			walk(c)
		end
	end
	walk(root)
end

-- Enter acts only as a whole key press on one part: OTClient sends a key as a down, then a press, then a press again
-- every ~30 ms while it is held (autoRepeatTicks > 0). A press counts when its own down came to the same part just
-- before it; a box that closed on the down (its press then reached us) or a held key's repeat does nothing.
local enterDown -- { widget, at }: the last Enter down a field or the character list took
local function wholeEnter(widget, autoRepeatTicks)
	local down = enterDown
	enterDown = nil
	return down ~= nil and down.widget == widget and g_clock.millis() - down.at < 500 and (tonumber(autoRepeatTicks) or 0) == 0
end

-- the parts drawn per size step and their styles (data/styles/42-lunaris-ui.otui)
local BAR = {
	exitButton = 'LunarisUiNavyButton', optionsButton = 'LunarisUiIconButton', soundButton = 'LunarisUiIconButton',
	whatsNewButton = 'LunarisUiIconButton', websiteButton = 'LunarisUiIconButton', discordButton = 'LunarisUiIconButton',
	bar = 'LunarisUiBar',
}
local STYLED = {
	login = {
		signCard = 'LunarisUiCard', eventsCard = 'LunarisUiCard', newsCard = 'LunarisUiCard', boostedCard = 'LunarisUiCard',
		signBand = 'LunarisUiBand', eventsBand = 'LunarisUiBand', newsBand = 'LunarisUiBand', boostedBand = 'LunarisUiBand',
		emailField = 'LunarisUiField', passwordField = 'LunarisUiField', rememberBox = 'LunarisUiCheck',
		loginButton = 'LunarisUiGoldButton', createButton = 'LunarisUiNavyButton', guidesButton = 'LunarisUiIconButton',
	},
	chars = {
		listCard = 'LunarisUiCard', accountCard = 'LunarisUiCard', eventsCard = 'LunarisUiCard', newsCard = 'LunarisUiCard',
		listBand = 'LunarisUiBand', accountBand = 'LunarisUiBand', eventsBand = 'LunarisUiBand', newsBand = 'LunarisUiBand',
		createCharacterButton = 'LunarisUiNavyButton', enterButton = 'LunarisUiGoldButton', logoutButton = 'LunarisUiIconButton',
	},
}
for _, styles in pairs(STYLED) do
	for id, style in pairs(BAR) do
		styles[id] = style
	end
end
local CARDS = { login = { 'sign', 'events', 'news', 'boosted' }, chars = { 'list', 'account', 'events', 'news' } }
local ICONS = {
	optionsButton = 'options', whatsNewButton = 'whatsnew', guidesButton = 'guides', websiteButton = 'website',
	discordButton = 'discord', logoutButton = 'logout', exitButton = 'exit',
}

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

local function setHeadingFont(widget)
	U.setText(widget, 'smallheading', step)
end
local function setLinkFont(widget)
	U.setText(widget, 'link', step)
end

-- a screen's parts at a new size step: their styles, corner marks, icons and fonts
local function applyStep(which)
	styledAt[which] = step
	for id, style in pairs(STYLED[which]) do
		local widget = find(which, id)
		if widget then
			widget:setStyle(style .. step.name)
		end
	end
	for _, name in ipairs(CARDS[which]) do
		find(which, name .. 'CornerLeft'):setImageSource('/images/lunaris/ui/corner_' .. step.name .. '_l')
		find(which, name .. 'CornerRight'):setImageSource('/images/lunaris/ui/corner_' .. step.name .. '_r')
	end
	for id, icon in pairs(ICONS) do
		local widget = find(which, id)
		if widget then
			S.setIcon(widget, icon)
		end
	end
	S.setIcon(find(which, 'soundButton'), soundOn() and 'sound' or 'mute')
	for _, id in ipairs({ 'activeHeading', 'nextHeading' }) do
		setHeadingFont(find(which, id))
	end
	if which == 'login' then
		child('passwordField'):setTextHidden(true)
		child('onlineDot'):setImageSource('/images/lunaris/ui/dot_' .. step.name)
		U.setText(child('emailLabel'), 'label', step)
		U.setText(child('passwordLabel'), 'label', step)
		setLinkFont(child('forgotLink'))
		U.setText(child('newHereLabel'), 'note', step)
		U.setText(child('onlineLabel'), 'button', step)
	else
		U.setText(find('chars', 'listSubtitle'), 'note', step)
		U.setText(find('chars', 'emptyText'), 'body', step)
		U.setText(find('chars', 'accountStatus'), 'subheading', step)
		setLinkFont(find('chars', 'manageLink'))
		setLinkFont(find('chars', 'vipLink'))
	end
end

-- a framed card: its shadow, its sheen, its corner marks, and its title band over its top edge (the band and the
-- shadow are the screen's: OTClient pulls a part that sticks out of its parent back inside)
local function placeCard(which, name, x, y, w, h)
	local overhang = P(12)
	local shadow = LunarisUiShadow
	U.place(find(which, name .. 'Shadow'), x - shadow.left, y - shadow.top, w + shadow.left + shadow.right, h + shadow.top + shadow.bottom)
	U.place(find(which, name .. 'Card'), x, y, w, h)
	local sheenIn = step.cardBorder + math.ceil(step.cardRadius / 2)
	U.place(find(which, name .. 'Sheen'), x + sheenIn, y + sheenIn, w - 2 * sheenIn, h - 2 * sheenIn)
	U.place(find(which, name .. 'CornerLeft'), x + P(5), y + h - P(5) - step.corner, step.corner, step.corner)
	U.place(find(which, name .. 'CornerRight'), x + w - P(5) - step.corner, y + h - P(5) - step.corner, step.corner, step.corner)
	local bandW = w + P(14)
	U.place(find(which, name .. 'Band'), x + w / 2 - bandW / 2, y - overhang, bandW, step.band)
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
			for _, wrappedLine in ipairs(U.wrap(line, width, kind, step)) do
				lines[#lines + 1] = wrappedLine
			end
		end
	end
	widget:setText(table.concat(lines, '\n'))
	return #lines * U.lineHeight(kind, step)
end

-- the Latest News card's words (both screens): the newest news (a click opens it) or a hint; returns its height and the
-- placing
local function newsContent(which, inner)
	local news = newsEntry()
	local title, text, url
	if news and news.headline then
		title = day(tonumber(news.date) or os.time()) .. ' \183 ' .. U.latin1(news.headline)
		text = news.url and tr('Click to read it on the website.') or ''
		url = news.url
	elseif news then
		title = U.latin1(news.title or '')
		text = U.latin1(news.text or '')
	else
		title, text = tr('No news yet.'), ''
	end
	find(which, 'newsBand'):setText(news and not news.headline and tr('Did You Know?') or tr('Latest News'))
	local titleH = block(find(which, 'newsTitle'), 'body', title, inner)
	local textH = block(find(which, 'newsText'), 'note', text, inner)
	find(which, 'newsTitle'):setColor(news and news.headline and '#f0d68a' or '#dfe4f6')
	local height = contentTop() + titleH + (textH > 0 and (P(6) + textH) or 0) + P(22)
	local function placeAt(x, y)
		U.place(find(which, 'newsTitle'), x, y + contentTop(), inner, titleH)
		U.place(find(which, 'newsText'), x, y + contentTop() + titleH + P(6), inner, textH)
		find(which, 'newsCard').lunarisUrl = url
	end
	return height, placeAt
end

-- a line cut at a word, with "..." after it, to fit a width (never inside a word: a first word too wide alone gives
-- "...")
local function withEllipsis(text, width, kind)
	local words = {}
	for word in tostring(text or ''):gmatch('%S+') do
		words[#words + 1] = word
	end
	while #words > 0 and U.textSize(table.concat(words, ' ') .. '...', kind, step).width > width do
		words[#words] = nil
	end
	return table.concat(words, ' ') .. '...'
end
-- a line as it fits a width: whole, or cut at a word with "..."
local function fitWords(text, width, kind)
	if U.textSize(text, kind, step).width <= width then
		return text
	end
	return withEllipsis(text, width, kind)
end

-- how the character list's news card shares its room (client chat 2, 2026-10-07): the newest post's words get
-- `natural` lines first, then older headlines as many rows as fit (after a gap), then the words the rest of the room.
-- Returns the lines of words and the rows of older headlines. Pure (deploy/ltc/feasibility/news_fill_test.lua)
function S.newsFill(room, lineH, rowH, gap, wordLines, olderCount, natural)
	local lines = math.min(natural, wordLines)
	local left = room - lines * lineH
	local rows = 0
	if olderCount > 0 then
		rows = math.max(0, math.min(olderCount, math.floor((left - gap) / rowH)))
		if rows > 0 then
			left = left - gap - rows * rowH
		end
	end
	local more = math.max(0, math.min(wordLines - lines, math.floor(left / lineH)))
	return lines + more, rows
end

-- the character list's Latest News card (client chat 2, 2026-10-07; the owner chose "fill it": with many characters the
-- card stood tall and held two lines): the newest post's date and headline (two lines at most), the start of its words,
-- older headlines while they fit (each opens its post), and "More News" at the foot. Its natural height (two lines of
-- words, no older headline) sets the right column; when the list makes the card taller the room is filled (S.newsFill;
-- with one post only, its words take all of it). Words are cut at a word with "..."; nothing reaches past the card.
-- Without posts (no answer from the login server) the card is the login screen's (a hint, or "No news yet.")
local NEWS_OLDER_ROWS = 6
local function charsNewsContent(inner)
	local post = posts[1]
	local older, excerpt, more = {}, find('chars', 'newsExcerpt'), find('chars', 'newsMore')
	for i = 1, NEWS_OLDER_ROWS do
		older[i] = find('chars', 'newsOlder' .. i)
		older[i]:setVisible(false)
	end
	if not post then
		excerpt:setVisible(false)
		more:setVisible(false)
		find('chars', 'newsText'):setVisible(true)
		return newsContent('chars', inner)
	end
	find('chars', 'newsBand'):setText(tr('Latest News'))
	find('chars', 'newsText'):setVisible(false)
	find('chars', 'newsText'):setText('')
	local top0 = contentTop()
	-- the newest post's date and headline, gold, two lines at most
	local title = find('chars', 'newsTitle')
	U.setText(title, 'body', step)
	title:setColor('#f0d68a')
	local titleLines = U.wrap(day(post.date or os.time()) .. ' \183 ' .. U.latin1(post.headline), inner, 'body', step)
	if #titleLines > 2 then
		titleLines = { titleLines[1], withEllipsis(table.concat(titleLines, ' ', 2), inner, 'body') }
	end
	title:setText(table.concat(titleLines, '\n'))
	local titleH = #titleLines * U.lineHeight('body', step)
	-- its words, wrapped (how many lines show is the room's)
	U.setText(excerpt, 'note', step)
	local wordLines = U.wrap(U.latin1(post.words or ''), inner, 'note', step)
	local lineH = U.lineHeight('note', step)
	local wordsGap = #wordLines > 0 and P(6) or 0
	-- older headlines: one line each
	local rowH = U.lineHeight('note', step) + P(6)
	local olderCount = math.min(NEWS_OLDER_ROWS, #posts - 1)
	-- "More News" at the foot (as Manage Account in Your Account)
	U.setText(more, 'link', step)
	more:setVisible(true)
	local linkH = U.lineHeight('link', step) + P(6)
	local fixedH = top0 + titleH + wordsGap + P(10) + linkH + P(18)
	local height = fixedH + math.min(2, #wordLines) * lineH
	local function placeAt(x, y, cardH)
		local room = math.max(0, (cardH or height) - fixedH)
		local lines, rows = S.newsFill(room, lineH, rowH, P(10), #wordLines, olderCount, 2)
		local shown = {}
		for i = 1, lines do
			shown[i] = wordLines[i]
		end
		if lines < #wordLines and lines > 0 then
			shown[lines] = withEllipsis(shown[lines] .. ' ' .. wordLines[lines + 1], inner, 'note')
		end
		excerpt:setText(table.concat(shown, '\n'))
		excerpt:setVisible(lines > 0)
		local cy = y + top0
		U.place(title, x, cy, inner, titleH)
		cy = cy + titleH + wordsGap
		U.place(excerpt, x, cy, inner, lines * lineH)
		cy = cy + lines * lineH
		if rows > 0 then
			cy = cy + P(10)
		end
		for i = 1, rows do
			local p, row = posts[i + 1], older[i]
			U.setText(row, 'note', step)
			row:setColor('#dfe4f6')
			row:setText(fitWords(day(p.date or os.time()) .. ' \183 ' .. U.latin1(p.headline), inner, 'note'))
			row.lunarisUrl = p.url
			row:setVisible(true)
			U.place(row, x, cy, inner, U.lineHeight('note', step))
			cy = cy + rowH
		end
		U.place(more, x, y + (cardH or height) - P(18) - linkH, U.textSize(more:getText(), 'link', step).width, linkH)
		find('chars', 'newsCard').lunarisUrl = post.url
	end
	return height, placeAt
end

-- the Events card's words (both screens): measured for a width, then placed; returns its height and the placing
local function eventsContent(which, inner)
	local lh = U.lineHeight('smallheading', step) + P(4)
	local activeLines, nextLines = eventLines()
	local none = #activeLines == 0 and #nextLines == 0
	if none then
		activeLines = { tr('No events planned right now.') }
	end
	local activeH = block(find(which, 'activeText'), 'body', table.concat(activeLines, '\n'), inner)
	local nextH = block(find(which, 'nextText'), 'body', table.concat(nextLines, '\n'), inner)
	local hasActive, hasNext = not none and activeH > 0, nextH > 0
	local nextGap = activeH > 0 and P(10) or 0
	local height = contentTop() + (hasActive and (lh + activeH) or activeH) + (hasNext and (nextGap + lh + nextH) or 0) + P(22)
	local function placeAt(x, y)
		local ey = y + contentTop()
		find(which, 'activeHeading'):setVisible(hasActive)
		if hasActive then
			U.place(find(which, 'activeHeading'), x, ey, inner, lh)
			ey = ey + lh
		end
		U.place(find(which, 'activeText'), x, ey, inner, activeH)
		ey = ey + activeH
		find(which, 'nextHeading'):setVisible(hasNext)
		find(which, 'nextText'):setVisible(hasNext)
		if hasNext then
			ey = ey + nextGap
			U.place(find(which, 'nextHeading'), x, ey, inner, lh)
			U.place(find(which, 'nextText'), x, ey + lh, inner, nextH)
		end
	end
	return height, placeAt
end

-- 2. the layout shared by both screens: the bar, the logo, the two columns
local function frame(which, w, h, centerId)
	local cx = math.floor(w / 2)
	-- the bar along the foot: four square buttons on the left; two and Exit (as wide as two, or three without a Discord
	-- invite) on the right, so the two groups mirror; the middle's own content
	local barH = step.bar
	U.place(find(which, 'bar'), 0, h - barH, w, barH)
	local b, gap, edge = step.button, P(10), P(22)
	local by = h - barH + math.floor((barH - b) / 2) + 1
	local left = which == 'login' and { 'optionsButton', 'soundButton', 'whatsNewButton', 'guidesButton' } or { 'logoutButton', 'optionsButton', 'soundButton', 'whatsNewButton' }
	for i, id in ipairs(left) do
		U.place(find(which, id), edge + (i - 1) * (b + gap), by, b, b)
	end
	local discord = (Services.discord or '') ~= ''
	local exitW = discord and (2 * b + gap) or (3 * b + 2 * gap)
	local exit = find(which, 'exitButton')
	U.place(exit, w - edge - exitW, by, exitW, b)
	exit:setTextOffset({ x = math.floor(step.icon / 2) + P(4), y = 0 })
	find(which, 'discordButton'):setVisible(discord)
	U.place(find(which, 'discordButton'), w - edge - exitW - gap - b, by, b, b)
	U.place(find(which, 'websiteButton'), w - edge - exitW - (discord and 2 or 1) * (gap + b), by, b, b)

	-- the columns: as wide as fits beside the logo, the same margin from each side
	local colW = P(340)
	local margin = math.max(P(24), math.min(P(80), math.floor((w - 2 * colW) * 0.12)))
	local moonY = U.moon(w, h, MOON_Y, MOON_R)
	local logoW = math.floor(math.min(U.logoWidth(w, h), w - 2 * (margin + colW) - 2 * P(16)))
	if logoW < P(300) then
		-- a narrow window: narrower columns, so the logo keeps its size
		colW = math.max(P(270), math.floor((w - P(300) - 2 * P(16)) / 2) - margin)
		logoW = math.floor(math.min(U.logoWidth(w, h), w - 2 * (margin + colW) - 2 * P(16)))
	end
	local logo = find(which, 'logo')
	local logoH
	logoW, logoH = U.logo(logo, logoW)
	U.place(logo, cx - math.floor(logoW / 2), math.floor(moonY - logoH / 2), logoW, logoH)
	return {
		cx = cx, b = b, barH = barH, colW = colW, margin = margin, inner = colW - 2 * P(24),
		leftX = margin, rightX = w - margin - colW, bottom = h - barH - P(26), gapCards = P(18) + P(12),
	}
end

-- 2a. the login screen
local function layoutLogin()
	local w, h = rootWidget:getWidth(), rootWidget:getHeight()
	if not shown.login or w <= 0 or h <= 0 then
		return
	end
	step = U.pickStep(w, h)
	if styledAt.login ~= step then
		applyStep('login')
	end
	local f = frame('login', w, h)
	local b, inner, top0 = f.b, f.inner, contentTop()

	-- the players online in the middle of the bar, the dot before the words
	local online = child('onlineLabel')
	online:setText(playersOnline and (playersOnline == 1 and tr('1 Player Online') or (tostring(playersOnline) .. ' ' .. tr('Players Online'))) or tr('Players Online'))
	local textW = U.textSize(online:getText(), 'button', step).width
	local dotW, lineH = step.dot, U.lineHeight('button', step)
	local gx = f.cx - math.floor((dotW + P(6) + textW) / 2)
	U.place(child('onlineDot'), gx, h - f.barH + math.floor((f.barH - dotW) / 2) + 1, dotW, dotW)
	child('onlineDot'):setOpacity(playersOnline and 1 or 0.35)
	U.place(online, gx + dotW + P(6), h - f.barH + math.floor((f.barH - lineH) / 2) + 1, textW + 2, lineH)

	-- the right column: Events, Latest News, Boosted Today, each as tall as its words
	local eventsH, placeEvents = eventsContent('login', inner)
	local newsH, placeNews = newsContent('login', inner)
	-- (the outfits at a whole multiple of their own 64 px: pixel art stays sharp)
	local creatureSize = U.pixelSize(64, P(64))
	local nameW = math.floor((inner - P(12)) / 2)
	local creatureNameH = block(child('boostedCreatureName'), 'note', boosted and boosted.creature or '', nameW)
	local bossNameH = block(child('boostedBossName'), 'note', boosted and boosted.boss or '', nameW)
	local namesH = math.max(creatureNameH, bossNameH, U.lineHeight('note', step))
	local boostedH = top0 + creatureSize + P(6) + namesH + P(18)

	local columnH = eventsH + f.gapCards + newsH + f.gapCards + boostedH
	local top = math.max(P(20), math.min(math.floor(h * 0.30), f.bottom - columnH))
	local x, y = f.rightX, top
	placeCard('login', 'events', x, y, f.colW, eventsH)
	placeEvents(x + P(24), y)
	y = y + eventsH + f.gapCards
	placeCard('login', 'news', x, y, f.colW, newsH)
	placeNews(x + P(24), y)
	y = y + newsH + f.gapCards
	placeCard('login', 'boosted', x, y, f.colW, boostedH)
	local half = math.floor(inner / 2)
	for i, id in ipairs({ 'boostedCreature', 'boostedBoss' }) do
		local x0 = x + P(24) + (i - 1) * half
		local creature = child(id)
		creature:setVisible(boosted ~= nil)
		U.place(creature, x0 + math.floor((half - creatureSize) / 2), y + top0, creatureSize, creatureSize)
		-- the outfit drawn as big as its box at every step
		creature:setCreatureSize(creatureSize)
		U.place(child(id .. 'Name'), x0 + math.floor((half - nameW) / 2), y + top0 + creatureSize + P(6), nameW, namesH)
	end

	-- the left column: Sign In, the same top and foot as the right column; the form in the middle of the room above a
	-- new player's way in
	local leftX, signH = f.leftX, columnH
	placeCard('login', 'sign', leftX, top, f.colW, signH)
	local labelH = U.lineHeight('label', step)
	local check = child('rememberBox')
	local forgotH = labelH + P(6)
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
	U.place(child('signDivider'), leftX + math.floor(f.colW * 0.2), dividerY, math.floor(f.colW * 0.6), 1)
	local roomForCreate = dividerY - (sy + forgotH + P(8))
	for _, id in ipairs({ 'createButton', 'newHereLabel', 'signDivider' }) do
		child(id):setVisible(roomForCreate >= 0)
	end
end

-- 2b. the character list
local characters = {}
local chosen = 1
local firstRow = 1
local rowsShown = 0

-- the characters, highest level first (characters the player hid on the website stay hidden, as before)
local function sortedCharacters()
	local list = {}
	for _, info in ipairs(type(G.characters) == 'table' and G.characters or {}) do
		if not info.hidden then
			list[#list + 1] = info
		end
	end
	table.sort(list, function(a, b)
		local la, lb = tonumber(a.level) or 0, tonumber(b.level) or 0
		if la ~= lb then
			return la > lb
		end
		return tostring(a.name) < tostring(b.name)
	end)
	return list
end

local function outfitOf(info)
	return { type = tonumber(info.outfitid) or 128, head = tonumber(info.headcolor) or 0, body = tonumber(info.torsocolor) or 0,
		legs = tonumber(info.legscolor) or 0, feet = tonumber(info.detailcolor) or 0, addons = tonumber(info.addonsflags) or 0 }
end

-- "VIP · 24 Days Left", "No VIP", a frozen or suspended account; and whether the Get VIP link shows. VIP is LunarisOT's
-- own, bought on the website: the login server's block (G.lunaris, login-tokens.diff) gives its end. The session's premium
-- time is the free premium every account has (D5), so the card said "VIP · 365 Days Left" to everyone (client chat,
-- 2026-10-05). A login server without the block: no status line (nothing said rather than something wrong).
local function accountWords()
	local account = type(G.characterAccount) == 'table' and G.characterAccount or {}
	local manage = tr('Manage your account and characters on our website.')
	if AccountStatus and account.status == AccountStatus.Frozen then
		return tr('Frozen Account'), tr('This account is frozen. See the website for why.'), false
	elseif AccountStatus and account.status == AccountStatus.Suspended then
		return tr('Suspended Account'), tr('This account is suspended. See the website for why.'), false
	end
	local vipUntil = type(G.lunaris) == 'table' and tonumber(G.lunaris.vipuntil) or nil
	if not vipUntil then
		return nil, manage, false
	end
	local left = vipUntil - os.time()
	if left > 0 then
		local days = math.ceil(left / 86400)
		return tr('VIP') .. ' \183 ' .. (days == 1 and tr('1 Day Left') or (tostring(days) .. ' ' .. tr('Days Left'))), manage, false
	end
	return tr('No VIP'), manage, true
end

-- the characters with a daily reward to collect: the login server's word (G.lunaris), then the game's while one plays
-- (onDailyRewardCollectionState), so the list is right when a player logs out to it
local function rewardReady(name)
	local list = type(G.lunaris) == 'table' and G.lunaris.dailyrewardready
	if type(list) ~= 'table' then
		return false
	end
	for _, n in ipairs(list) do
		if n == name then
			return true
		end
	end
	return false
end
local function setRewardReady(name, ready)
	if type(G.lunaris) ~= 'table' or not name or name == '' then
		return
	end
	local kept = {}
	for _, n in ipairs(type(G.lunaris.dailyrewardready) == 'table' and G.lunaris.dailyrewardready or {}) do
		if n ~= name then
			kept[#kept + 1] = n
		end
	end
	if ready then
		kept[#kept + 1] = name
	end
	G.lunaris.dailyrewardready = kept
end
-- (the game's states: 0 collected, 1 not collected yet, 2 not available)
function S.onDailyRewardState(state)
	setRewardReady(g_game.getCharacterName(), tonumber(state) == 1)
end

-- the rows on screen by character number. Choosing a character (a click, Up, Down) only moves the gold mark: the rows
-- stay, so the walking outfits never start over and the second click of a double-click lands on the row the first one
-- did (client chat, 2026-10-05: the list was made again at every click, so a double-click never reached a row)
local rowsOnScreen = {}
-- a double-click: two clicks on the same character within Windows' own default time (OTClient counts only two presses
-- within 200 ms on one widget, which most players' double-clicks are not)
local DOUBLE_CLICK_MS = 500
local lastClick = { index = 0, at = 0 }
-- (the preview of the chosen character under the rows, below)
local updatePreview

local function markChosen()
	for i, parts in pairs(rowsOnScreen) do
		parts.row:setOn(i == chosen)
		parts.name:setColor(i == chosen and '#fff6dc' or '#f6ecd0')
	end
	updatePreview()
end

-- a character chosen: its row marked, the list scrolled to it when it is not on screen
local function choose(i)
	chosen = math.max(1, math.min(#characters, i))
	if rowsOnScreen[chosen] then
		markChosen()
	else
		S.layoutCharacters()
	end
end

-- The outfits (owner, 2026-10-05: "slightly bigger ... let's not sacrifice on quality ... make sure everything still
-- continues to line up properly"). OTClient draws a character into a 64 px picture, then scales the picture; only a whole
-- multiple keeps pixel art sharp, so the picture is 1x in the smallest layout and 2x from the next one on. Where the
-- characters draw in that picture was measured in the client (client chat, 2026-10-05: five outfits, with and without
-- addons, over a whole walking step): within x 7..48 and y 2..48, standing on y 48. That band is what must fit a row, and
-- its middle, OUTFIT_MIDDLE, goes to the middle of the outfit's place. (OTClient's own size of an outfit leaves the addons
-- out, so it can't place them.)
local OUTFIT_BAND = 48
local OUTFIT_MIDDLE = { x = 28, y = 27 }
local OUTFIT_WIDE = 42 -- (x 7..48: the band's width)
-- the first of these kinds of text the words fit in at this width (else the last)
local function fittingKind(text, kinds, width)
	for i, kind in ipairs(kinds) do
		if i == #kinds or U.textSize(text, kind, step).width <= width then
			return kind
		end
	end
end
local function outfitScale()
	return step.u >= 1.25 and 2 or 1
end
-- a row's height in this layout: the layout's own, or taller where the 2x characters need it (stretching a row's picture is
-- clean: it is one flat colour inside its edge)
local function rowHeight()
	return math.max(step.row, OUTFIT_BAND * outfitScale() + 2 * P(4))
end

local function layoutRows(list, x, y, width, height)
	local box = find('chars', 'listBox')
	box:destroyChildren()
	rowsOnScreen = {}
	U.place(box, x, y, width, math.max(1, height))
	local rowH, gap = rowHeight(), P(8)
	local scale = outfitScale()
	rowsShown = math.max(1, math.floor((height + gap) / (rowH + gap)))
	firstRow = math.max(1, math.min(firstRow, #list - rowsShown + 1))
	if chosen < firstRow then
		firstRow = chosen
	elseif chosen >= firstRow + rowsShown then
		firstRow = chosen - rowsShown + 1
	end
	-- the outfit's place at the row's left, a square as tall as the row
	local slot = rowH
	for i = firstRow, math.min(#list, firstRow + rowsShown - 1) do
		local info = list[i]
		local ry = y + (i - firstRow) * (rowH + gap)
		local row = g_ui.createWidget('LunarisUiRow' .. step.name, box)
		U.place(row, x, ry, width, rowH)
		row:setOn(i == chosen)
		-- a click chooses; a second click on the same character soon after enters the game with it
		row.onClick = function()
			local now = g_clock.millis()
			local double = lastClick.index == i and now - lastClick.at <= DOUBLE_CLICK_MS
			lastClick.index, lastClick.at = double and 0 or i, now
			choose(i)
			if double then
				S.enterGame()
			end
			return true
		end
		local creature = g_ui.createWidget('UICreature', row)
		creature:setId('outfit')
		creature:setPhantom(true)
		creature:setOutfit(outfitOf(info))
		-- the widget is the outfit's place, inside the row (OTClient moves a part that sticks out of its parent back inside:
		-- a 2x picture placed as a widget was pushed down and stood below its row); the picture starts at its padding corner,
		-- which may lie outside the widget, so the band's middle lands on the place's middle. (setCreatureSize also sizes the
		-- widget, to at most 255 px: it comes first, the place after it)
		creature:setCreatureSize(64 * scale)
		U.place(creature, x + P(8), ry, slot, rowH)
		creature:setPaddingLeft(math.floor(slot / 2) - OUTFIT_MIDDLE.x * scale)
		creature:setPaddingTop(math.floor(rowH / 2) - OUTFIT_MIDDLE.y * scale)
		-- (owner, 2026-10-05: the characters move) each walks in place, at the pace of the boosted creature and boss on the
		-- login screen; the animation stops by itself when the row goes
		local walker = creature:getCreature()
		if walker then
			walker:setStaticWalking(1000)
		end
		local textX = x + P(8) + slot + P(10)
		local textW = width - (textX - x) - P(10)
		-- a daily reward to collect: a gold gift at the row's right (its words on hover, and under the list for the chosen
		-- one); a click on it is a click on the row
		if rewardReady(info.name) then
			local icon = step.icon
			local gift = g_ui.createWidget('UIWidget', row)
			gift:setId('reward')
			gift:setFocusable(false)
			gift:setImageSource('/images/lunaris/ui/icon_gift_' .. step.name)
			gift:setImageColor('#f0d68a')
			gift:setTooltip(tr('Daily reward ready to collect'))
			gift.onClick = function()
				return row.onClick()
			end
			U.place(gift, x + width - P(14) - icon, ry + math.floor((rowH - icon) / 2), icon, icon)
			textW = textW - icon - P(8)
		end
		local name = g_ui.createWidget('UILabel', row)
		name:setPhantom(true)
		name:setTextAlign(AlignLeft)
		U.setText(name, 'name', step)
		name:setColor(i == chosen and '#fff6dc' or '#f6ecd0')
		local nameH = U.lineHeight('name', step) + P(2)
		local detail = g_ui.createWidget('UILabel', row)
		detail:setPhantom(true)
		detail:setTextAlign(AlignLeft)
		U.setText(detail, 'note', step)
		local detailH = U.lineHeight('note', step)
		local textTop = ry + math.floor((rowH - nameH - P(2) - detailH) / 2)
		U.place(name, textX, textTop, textW, nameH)
		U.place(detail, textX, textTop + nameH + P(2), textW, detailH)
		rowsOnScreen[i] = { row = row, name = name }
		-- (a name too long for the row ends with "...")
		name:setText(U.fitLine(U.latin1(info.name or ''), textW, 'name', step))
		local vocation = U.latin1(tostring(info.vocation or ''))
		detail:setText(U.fitLine(tr('Level') .. ' ' .. tostring(info.level or '?') .. (vocation ~= '' and (' \183 ' .. vocation) or ''), textW, 'note', step))
	end
end

-- the preview of the chosen character (owner, 2026-10-05): under the rows after a gold line, the character large and
-- walking (a whole multiple of its picture again, one more than the rows': 2x in the smallest layout, then 3x; setCreatureSize
-- takes at most 255 px), its name, level and vocation beside it, and "Daily Reward Ready" when it has one
local PREVIEW_PARTS = { 'previewDivider', 'previewOutfit', 'previewName', 'previewDetail', 'previewRewardIcon', 'previewReward' }
local function previewScale()
	return math.min(3, outfitScale() + 1)
end
local function previewHeight()
	return OUTFIT_BAND * previewScale() + 2 * P(6)
end
-- the room it takes at the card's foot: the gold line with a gap above and below it, then the panel
local function previewRoom()
	return P(12) + 1 + P(12) + previewHeight()
end
local preview = { x = 0, y = 0, width = 0, shownName = nil }

updatePreview = function()
	local info = characters[chosen]
	local parts = {}
	for _, id in ipairs(PREVIEW_PARTS) do
		parts[id] = find('chars', id)
	end
	for _, widget in pairs(parts) do
		widget:setVisible(info ~= nil)
	end
	if not info then
		preview.shownName = nil
		return
	end
	local scale = previewScale()
	local panelH = previewHeight()
	-- (as wide as the character really draws, x 7..48 of its picture, so the words get the rest)
	local slot = OUTFIT_WIDE * scale + P(12)
	local x, y, width = preview.x, preview.y, preview.width
	U.place(parts.previewDivider, x, y, width, 1)
	local py = y + 1 + P(12)
	-- (a new character: its outfit, walking from the start; the same one keeps walking)
	local outfit = parts.previewOutfit
	if preview.shownName ~= info.name then
		preview.shownName = info.name
		outfit:setOutfit(outfitOf(info))
		local walker = outfit:getCreature()
		if walker then
			walker:setStaticWalking(1000)
		end
	end
	outfit:setCreatureSize(64 * scale)
	U.place(outfit, x, py, slot, panelH)
	outfit:setPaddingLeft(math.floor(slot / 2) - OUTFIT_MIDDLE.x * scale)
	outfit:setPaddingTop(math.floor(panelH / 2) - OUTFIT_MIDDLE.y * scale)
	-- the words beside it, together in the panel's middle; a long name or a narrow window takes the next smaller title
	-- size, and only a name too long even for the smallest is cut (at 1020 x 644 "Keys Tester Ten" was)
	local tx = x + slot + P(8)
	local tw = width - (tx - x)
	local name = U.latin1(info.name or '')
	local nameKind = fittingKind(name, { 'heading', 'subheading', 'smallheading' }, tw)
	local nameH = U.lineHeight(nameKind, step) + P(2)
	local detailH = U.lineHeight('body', step)
	local reward = rewardReady(info.name)
	local rewardH = reward and math.max(U.lineHeight('label', step), step.icon) or 0
	local textH = nameH + P(4) + detailH + (reward and (P(10) + rewardH) or 0)
	local ty = py + math.floor((panelH - textH) / 2)
	U.setText(parts.previewName, nameKind, step)
	parts.previewName:setText(U.fitLine(name, tw, nameKind, step))
	U.place(parts.previewName, tx, ty, tw, nameH)
	U.setText(parts.previewDetail, 'body', step)
	local vocation = U.latin1(tostring(info.vocation or ''))
	parts.previewDetail:setText(U.fitLine(tr('Level') .. ' ' .. tostring(info.level or '?') .. (vocation ~= '' and (' \183 ' .. vocation) or ''), tw, 'body', step))
	U.place(parts.previewDetail, tx, ty + nameH + P(4), tw, detailH)
	parts.previewRewardIcon:setVisible(reward)
	parts.previewReward:setVisible(reward)
	if reward then
		local ry = ty + nameH + P(4) + detailH + P(10)
		local icon = step.icon
		parts.previewRewardIcon:setImageSource('/images/lunaris/ui/icon_gift_' .. step.name)
		U.place(parts.previewRewardIcon, tx, ry + math.floor((rewardH - icon) / 2), icon, icon)
		local lw = tw - icon - P(8)
		-- (the full words in the label size, else smaller, else the short words: never cut)
		local words, kind = tr('Daily Reward Ready'), 'label'
		if U.textSize(words, 'label', step).width > lw then
			kind = 'note'
			if U.textSize(words, 'note', step).width > lw then
				words = tr('Reward Ready')
			end
		end
		U.setText(parts.previewReward, kind, step)
		parts.previewReward:setColor('#f0d68a')
		parts.previewReward:setText(U.fitLine(words, lw, kind, step))
		U.place(parts.previewReward, tx + icon + P(8), ry + math.floor((rewardH - U.lineHeight(kind, step)) / 2), lw, U.lineHeight(kind, step))
	end
end

function S.layoutCharacters()
	local w, h = rootWidget:getWidth(), rootWidget:getHeight()
	if not shown.chars or w <= 0 or h <= 0 then
		return
	end
	step = U.pickStep(w, h)
	if styledAt.chars ~= step then
		applyStep('chars')
	end
	local f = frame('chars', w, h)
	local b, inner, top0 = f.b, f.inner, contentTop()
	-- Enter: the big gold button in the middle of the bar
	local enterW = P(220)
	U.place(find('chars', 'enterButton'), f.cx - math.floor(enterW / 2), h - f.barH + math.floor((f.barH - b) / 2) + 1, enterW, b)

	-- the right column: Your Account, Events and Latest News, each as tall as its words; the list beside them as tall as
	-- the three (or taller when the characters need it, the last card then reaching down with it)
	local status, words, offerVip = accountWords()
	local statusLine = find('chars', 'accountStatus')
	statusLine:setVisible(status ~= nil)
	statusLine:setText(status and U.fitLine(status, inner, 'subheading', step) or '')
	-- (the status line and its gap; none when the login server said nothing about VIP)
	local statusH = U.lineHeight('subheading', step) + P(2)
	local statusRoom = status and (statusH + P(6)) or 0
	local textH = block(find('chars', 'accountText'), 'note', words, inner)
	local linkH = U.lineHeight('link', step) + P(6)
	local accountH = top0 + statusRoom + textH + P(10) + linkH + P(18)
	local eventsH, placeEvents = eventsContent('chars', inner)
	local newsH, placeNews = charsNewsContent(inner)
	local columnH = accountH + f.gapCards + eventsH + f.gapCards + newsH
	characters = sortedCharacters()
	local subH = U.lineHeight('note', step)
	local rowsNeeded = math.max(1, #characters)
	local room = #characters > 0 and previewRoom() or 0
	local listNeed = top0 + subH + P(12) + rowsNeeded * (rowHeight() + P(8)) - P(8) + room + P(22)
	local blockH = math.max(columnH, listNeed)
	local top = math.max(P(20), math.min(math.floor(h * 0.30), f.bottom - blockH))
	blockH = math.min(blockH, f.bottom - top)
	local x = f.rightX
	placeCard('chars', 'account', x, top, f.colW, accountH)
	U.place(statusLine, x + P(24), top + top0, inner, statusH)
	U.place(find('chars', 'accountText'), x + P(24), top + top0 + statusRoom, inner, textH)
	-- Manage Account, and Get VIP beside it for an account with no VIP
	local linkY = top + top0 + statusRoom + textH + P(10)
	local manage, vip = find('chars', 'manageLink'), find('chars', 'vipLink')
	local manageW = U.textSize(manage:getText(), 'link', step).width
	U.place(manage, x + P(24), linkY, manageW, linkH)
	vip:setVisible(offerVip)
	U.place(vip, x + P(24) + manageW + P(20), linkY, U.textSize(vip:getText(), 'link', step).width, linkH)
	local ey = top + accountH + f.gapCards
	placeCard('chars', 'events', x, ey, f.colW, eventsH)
	placeEvents(x + P(24), ey)
	local ny = ey + eventsH + f.gapCards
	local newsCardH = math.max(newsH, top + blockH - ny)
	placeCard('chars', 'news', x, ny, f.colW, newsCardH)
	placeNews(x + P(24), ny, newsCardH)

	-- the left column: the list, the same top and foot as the right column
	local listH = blockH
	placeCard('chars', 'list', f.leftX, top, f.colW, listH)
	chosen = math.max(1, math.min(chosen, #characters))
	local subtitle = find('chars', 'listSubtitle')
	local areaY = top + top0 + subH + P(12)
	-- the preview at the card's foot; the rows above it
	local areaBottom = top + listH - P(22) - room
	local areaH = areaBottom - areaY
	preview.x, preview.y, preview.width = f.leftX + P(24), areaBottom + P(12), inner
	local rowsFit = math.max(1, math.floor((areaH + P(8)) / (rowHeight() + P(8))))
	subtitle:setText(#characters > rowsFit and (tr('Highest level first') .. ' \183 ' .. tr('scroll for more')) or tr('Highest level first'))
	U.place(subtitle, f.leftX + P(24), top + top0, inner, subH)
	local empty = #characters == 0
	find('chars', 'emptyText'):setVisible(empty)
	find('chars', 'createCharacterButton'):setVisible(empty)
	find('chars', 'enterButton'):setEnabled(not empty)
	if empty then
		find('chars', 'listBox'):destroyChildren()
		rowsOnScreen = {}
		updatePreview()
		local emptyH = block(find('chars', 'emptyText'), 'body', tr('You have no characters yet. Make one on the website.'), inner)
		U.place(find('chars', 'emptyText'), f.leftX + P(24), areaY + P(10), inner, emptyH)
		U.place(find('chars', 'createCharacterButton'), f.leftX + P(24), areaY + P(10) + emptyH + P(16), inner, b)
		return
	end
	layoutRows(characters, f.leftX + P(24), areaY, inner, areaH)
	updatePreview()
end

local function layout()
	if shown.login then
		layoutLogin()
	end
	if shown.chars then
		S.layoutCharacters()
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
	if not window or not roots.login then
		return
	end
	syncing = true
	-- (another Lunaris Client window may have remembered or forgotten this computer's device since: client chat 3)
	if EnterGame and EnterGame.refreshDevice then
		EnterGame.refreshDevice()
	end
	child('emailField'):setText(window:getChildById('accountNameTextEdit'):getText())
	child('passwordField'):setText('')
	child('rememberBox'):setChecked(window:getChildById('rememberEmailBox'):isChecked())
	remembered = EnterGame and EnterGame.hasRememberedDevice and EnterGame.hasRememberedDevice() or false
	updatePasswordHint()
	syncing = false
end

-- the Sign In card's box and hint after client_entergame's (EnterGame.refreshDevice: another Lunaris Client window
-- remembered or forgot this computer's device; client chat 3). Also while the card is up: OK on "Please enter your
-- password." shows it again without a new sync
local function syncRemembered()
	local window = enterGameWindow()
	if not window or not roots.login then
		return
	end
	local was = syncing
	syncing = true
	child('rememberBox'):setChecked(window:getChildById('rememberEmailBox'):isChecked())
	syncing = was
	remembered = EnterGame and EnterGame.hasRememberedDevice and EnterGame.hasRememberedDevice() or false
	updatePasswordHint()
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

-- the login screen shows while client_entergame's window would: its window and the old panels stay hidden
function S.show()
	if not roots.login then
		return
	end
	local window = enterGameWindow()
	if window and window:isVisible() then
		window:hide()
	end
	S.hideOldPanels()
	if not shown.login then
		S.hideCharacters()
		shown.login = true
		roots.login:show()
		syncFromEnterGame()
		layoutLogin()
	end
	-- (part 0) the keys go to the field still to fill: the e-mail when it is empty, else the password; also when the
	-- screen was up already (OK on "Please enter your password." shows it again)
	local email, password = child('emailField'), child('passwordField')
	if email:getText() == '' then
		focusChain(email)
	elseif password:getText() == '' or not (email:isActive() or password:isActive()) then
		focusChain(password)
	end
end

function S.hide()
	shown.login = false
	if roots.login then
		roots.login:hide()
	end
end

-- 3b. the character list drives client_entergame's (hidden) character list
function S.showCharacters()
	if not roots.chars then
		return
	end
	local window = charactersWindow()
	if window and window:isVisible() then
		window:hide()
	end
	S.hideOldPanels()
	S.hide()
	if not shown.chars then
		shown.chars = true
		roots.chars:show()
		-- the last character played first chosen, as before
		local list = sortedCharacters()
		local lastName, lastWorld = g_settings.get('last-used-character'), g_settings.get('last-used-world')
		chosen = 1
		for i, info in ipairs(list) do
			if info.name == lastName and info.worldName == lastWorld then
				chosen = i
			end
		end
		firstRow = 1
		S.layoutCharacters()
		focusChain(find('chars', 'listCard'))
	end
end

function S.hideCharacters()
	shown.chars = false
	if roots.chars then
		roots.chars:hide()
	end
end

-- Enter: the chosen character focused in client_entergame's list, then its own login
function S.enterGame()
	-- (once: the list hides as the login starts, so a double-click's second click, Enter or the Enter button pressed
	-- again, never starts a second login)
	if not shown.chars then
		return
	end
	local info = characters[chosen]
	local window = charactersWindow()
	local list = window and window:getChildById('characters')
	if not info or not list or not CharacterList or not CharacterList.doLogin then
		return
	end
	for _, row in ipairs(list:getChildren()) do
		if row.characterName == info.name and row.worldName == info.worldName then
			list:focusChild(row, KeyboardFocusReason)
			S.hideCharacters()
			CharacterList.doLogin()
			return
		end
	end
	g_logger.warning('[screen] ' .. tostring(info.name) .. ' is not in the character list')
end

local function hookCharactersWindow()
	local window = charactersWindow()
	if not window or window.lunarisHooked then
		return
	end
	window.lunarisHooked = true
	-- (part 0: hidden behind our list, it must never hold the keyboard)
	window:setFocusable(false)
	connect(window, { onVisibilityChange = function(widget, visible)
		if visible then
			S.showCharacters()
		end
	end })
	if window:isVisible() then
		S.showCharacters()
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

-- (the screens are laid out again only when what they show changes: a still screen stays still)
local function onPlayersOnline(value)
	if tonumber(value) == playersOnline then
		return
	end
	playersOnline = tonumber(value)
	layout()
end

local function onCalendar(data)
	calendar = data
	layout()
end

-- client_bottommenu turns to its next news or hint every 12 seconds: the Latest News card keeps the newest news, so only
-- a card that shows hints (no news) changes
local newsShown
local function onEntry()
	local bottom = modules.client_bottommenu
	if bottom and bottom.getLunarisEntries then
		entries = bottom.getLunarisEntries() or {}
		posts = bottom.getLunarisNews and bottom.getLunarisNews() or {}
		entryIndex = entryIndex + 1
		local news = newsEntry()
		local key = news and table.concat({ tostring(news.headline), tostring(news.date), tostring(news.title), tostring(news.text), tostring(news.url) }, '|') or ''
		-- (the character list shows every post: a change there lays the screens out again too)
		for _, post in ipairs(posts) do
			key = key .. '|' .. tostring(post.url) .. ':' .. tostring(post.date)
		end
		if key == newsShown then
			return
		end
		newsShown = key
		layout()
	end
end

-- 5. setup
local function setupBar(which)
	find(which, 'optionsButton').onClick = function()
		if modules.client_options and modules.client_options.toggle then
			modules.client_options.toggle()
		end
	end
	find(which, 'soundButton').onClick = function()
		-- (the options module's own toggle is local to it, so this button used to do nothing: its setOption, as the
		-- game's sound button does)
		local options = modules.client_options
		if options and options.setOption then
			options.setOption('enableAudio', not soundOn())
		end
		for _, other in ipairs({ 'login', 'chars' }) do
			if styledAt[other] then
				local saved = step
				step = styledAt[other]
				S.setIcon(find(other, 'soundButton'), soundOn() and 'sound' or 'mute')
				step = saved
			end
		end
	end
	find(which, 'whatsNewButton').onClick = function()
		-- the installed release's notes; a build that came without a release has none: the website's Changelog then
		-- (the button did nothing there)
		if not (LunarisLaunch and LunarisLaunch.showWhatsNew and LunarisLaunch.showWhatsNew()) then
			g_platform.openUrl((Services.website or '') .. '/changelog')
		end
	end
	find(which, 'websiteButton').onClick = function() g_platform.openUrl(Services.website or '') end
	find(which, 'discordButton').onClick = function() g_platform.openUrl(Services.discord or '') end
	find(which, 'exitButton').onClick = function() g_app.exit() end
end

-- 5. for the test scripts (deploy/ltc/feasibility), which play through these screens as a player would: which screen
-- shows, a part of it (to type into or click), and a character chosen by name as a click on its row would
function S.showing(which)
	return shown[which] == true
end

function S.find(which, id)
	return find(which, id)
end

function S.choose(name)
	for i, info in ipairs(characters) do
		if info.name == name then
			choose(i)
			return true
		end
	end
	return false
end

function S.init()
	roots.login = g_ui.displayUI('screen')
	roots.login:hide()
	roots.chars = g_ui.displayUI('characters')
	roots.chars:hide()
	-- (part 0: the keys go to the two fields and to the list, nowhere else)
	keysOnly(roots.login, { 'emailField', 'passwordField' })
	keysOnly(roots.chars, { 'listBox' })
	setupBar('login')
	setupBar('chars')

	-- the login screen
	child('guidesButton').onClick = function() g_platform.openUrl(Services.guides or Services.website or '') end
	child('loginButton').onClick = S.login
	child('createButton').onClick = function() g_platform.openUrl(Services.createAccount or Services.website or '') end
	local forgot = child('forgotLink')
	forgot.onClick = function() g_platform.openUrl(Services.lostAccount or Services.websites or '') end
	forgot.onHoverChange = function(widget, hovered) widget:setColor(hovered and '#fff3c4' or '#f0d68a') end
	for _, which in ipairs({ 'login', 'chars' }) do
		find(which, 'newsCard').onClick = function(widget)
			if widget.lunarisUrl then
				g_platform.openUrl(widget.lunarisUrl)
			end
		end
	end
	-- the character list's older headlines open their posts, More News the website's news (charsNewsContent)
	for i = 1, NEWS_OLDER_ROWS do
		local row = find('chars', 'newsOlder' .. i)
		row.onClick = function(widget)
			if widget.lunarisUrl then
				g_platform.openUrl(widget.lunarisUrl)
			end
		end
		row.onHoverChange = function(widget, hovered) widget:setColor(hovered and '#f0d68a' or '#dfe4f6') end
	end
	local moreNews = find('chars', 'newsMore')
	moreNews.onClick = function() g_platform.openUrl(Services.news or Services.website or '') end
	moreNews.onHoverChange = function(widget, hovered) widget:setColor(hovered and '#fff3c4' or '#f0d68a') end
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
	-- Enter logs in; Tab goes from the e-mail to the password and back. Enter counts only as a whole key press in the
	-- field: its down and its press both here (a box that closed on the down left the press here) and no held key's repeat
	for _, id in ipairs({ 'emailField', 'passwordField' }) do
		child(id).onKeyDown = function(widget, keyCode)
			if keyCode == KeyEnter then
				enterDown = { widget = widget, at = g_clock.millis() }
			end
			return false
		end
		child(id).onKeyPress = function(widget, keyCode, keyboardModifiers, autoRepeatTicks)
			if keyCode == KeyEnter then
				if wholeEnter(widget, autoRepeatTicks) then
					S.login()
				end
				return true
			elseif keyCode == KeyTab then
				child(id == 'emailField' and 'passwordField' or 'emailField'):focus()
				return true
			end
			return false
		end
	end

	-- the character list
	local logout = find('chars', 'logoutButton')
	logout.onClick = function()
		S.hideCharacters()
		if CharacterList and CharacterList.hide then
			CharacterList.hide(true)
		end
	end
	-- (looked up at each click, as the keys and the double-click do)
	find('chars', 'enterButton').onClick = function() S.enterGame() end
	find('chars', 'createCharacterButton').onClick = function() g_platform.openUrl(Services.websites or Services.website or '') end
	local manage = find('chars', 'manageLink')
	manage.onClick = function() g_platform.openUrl(Services.websites or Services.website or '') end
	manage.onHoverChange = function(widget, hovered) widget:setColor(hovered and '#fff3c4' or '#f0d68a') end
	-- Get VIP: the website's VIP & Loyalty page
	local vipLink = find('chars', 'vipLink')
	vipLink.onClick = function() g_platform.openUrl(Services.vip or ((Services.website or '') .. '/vip')) end
	vipLink.onHoverChange = function(widget, hovered) widget:setColor(hovered and '#fff3c4' or '#f0d68a') end
	find('chars', 'eventsCard').onClick = function() g_platform.openUrl(Services.events or Services.website or '') end
	local listCard = find('chars', 'listCard')
	-- Up and Down choose, Enter enters. Enter on its key PRESS, as OTClient's own list does (its window's onEnter): a key
	-- comes as a down and then a press, and a login started on the down left the press to the "Connecting to game
	-- server..." box, whose Enter is Cancel (client chat's deep check, 2026-10-05: the login was cancelled at once)
	-- (and only a whole key press here: its down and its press both on the list, no held key's repeat. A box that closed
	-- on the down, as What's New did, left the press here and it logged in; a held Enter went on to log in and cancel
	-- again and again: the client chat's review, 2026-10-06)
	listCard.onKeyDown = function(widget, keyCode)
		if keyCode == KeyUp or keyCode == KeyDown then
			choose(chosen + (keyCode == KeyUp and -1 or 1))
			return true
		elseif keyCode == KeyEnter then
			enterDown = { widget = widget, at = g_clock.millis() }
			return true
		end
		return false
	end
	listCard.onKeyPress = function(widget, keyCode, keyboardModifiers, autoRepeatTicks)
		if keyCode == KeyEnter then
			if wholeEnter(widget, autoRepeatTicks) then
				S.enterGame()
			end
			return true
		end
		return false
	end
	-- the mouse wheel scrolls a long list a row at a time
	listCard.onMouseWheel = function(widget, mousePos, direction)
		local last = math.max(1, #characters - rowsShown + 1)
		firstRow = math.max(1, math.min(last, firstRow + (direction == MouseWheelUp and -1 or 1)))
		if chosen < firstRow then
			chosen = firstRow
		elseif chosen >= firstRow + rowsShown then
			chosen = firstRow + rowsShown - 1
		end
		S.layoutCharacters()
		return true
	end

	-- client_entergame's windows: whenever one would show, our screen shows instead (and, part 0, the hidden window
	-- never holds the keyboard)
	local window = enterGameWindow()
	if window then
		window:setFocusable(false)
		connect(window, { onVisibilityChange = function(widget, visible)
			if visible then
				S.show()
			end
		end })
	end
	wrap(EnterGame, 'hide', function() S.hide() end)
	wrap(EnterGame, 'refreshDevice', function() syncRemembered() end)
	wrap(EnterGame, 'showPanels', function() if shown.login or shown.chars then S.hideOldPanels() end end)
	wrap(CharacterList, 'create', hookCharactersWindow)
	wrap(CharacterList, 'hide', function() S.hideCharacters() end)
	wrap(modules.client_topmenu, 'setPlayersOnline', onPlayersOnline)
	wrap(modules.client_bottommenu, 'setEventsSchedulerCalender', onCalendar)
	wrap(modules.client_bottommenu, 'setBoostedCreatureAndBoss', setBoosted)
	wrap(modules.client_bottommenu, 'showLunarisEntry', onEntry)
	connect(rootWidget, { onGeometryChange = layout })
	connect(g_game, { onGameStart = S.onGameStart, onGameEnd = S.onGameEnd, onDailyRewardCollectionState = S.onDailyRewardState })
	hookCharactersWindow()
	if window and window:isVisible() then
		S.show()
	end
end

function S.onGameStart()
	S.hide()
	S.hideCharacters()
end

-- after a game the old panels come back with client_entergame's own showPanels: hidden again behind our screens
function S.onGameEnd()
	addEvent(function()
		if shown.login or shown.chars then
			S.hideOldPanels()
		end
	end)
end

function S.terminate()
	disconnect(rootWidget, { onGeometryChange = layout })
	disconnect(g_game, { onGameStart = S.onGameStart, onGameEnd = S.onGameEnd, onDailyRewardCollectionState = S.onDailyRewardState })
	for i = #wrapped, 1, -1 do
		local w = wrapped[i]
		w[1][w[2]] = w[3]
	end
	wrapped = {}
	-- (client_entergame's windows take the keyboard again without our screens)
	for _, window in pairs({ login = enterGameWindow(), chars = charactersWindow() }) do
		window:setFocusable(true)
	end
	for which, root in pairs(roots) do
		root:destroy()
		roots[which] = nil
	end
	shown.login, shown.chars = false, false
	styledAt = {}
end
