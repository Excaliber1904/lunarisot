-- The Lunaris Client's Reward Wall test (the reward wall chat, 2026-10-07; the owner: "when highlighting over options,
-- there is text in the background and is shown under the text when you hover over another option ... mainly when
-- highlighting over the resting area bonuses"). Test only, never shipped: deploy/ltc/feasibility/rewardwall-run.ps1 puts
-- this mod in mods\ with creds.txt and takes both away again, while deploy/tests/rw_wall_scene.lua (server 2) gives
-- "Reward Tester" a known daily reward state and says so ("[rw-scene] open", "taken", "done").
-- Every mouse move and click is a real Windows message to the client's window: for each "[RWALL] DO <n> <action> <args>"
-- line the runner does it (real-input.ps1) and writes <n> into ack.txt. After each move onto a bonus, a reward, a reward's
-- status or the streak's boxes, this mod reads what every text part of the info box holds (getText) and what it really
-- draws (getDrawText: OTClient's m_drawText, the words drawText paints), checks the words a player must see, that no
-- other text is drawn there, and that the words stay inside the box; after each move away, that the box draws nothing.
-- It also opens the wall twice (the labels under the rewards must not pile up) and checks the timer, the status line,
-- the Instant Reward Access box and the footer's buttons, and (playtest chat B, 2026-10-14) the wall's layout as
-- CipSoft's client draws it at 1280 x 800 and 1020 x 644 (checkLayout). Lines "[RWALL] PASS/FAIL ...", then "[RWALL]
-- DONE <p> passed, <f> failed".
RewardWallTest = {}
local T = RewardWallTest
T.passed, T.failed = 0, 0
local finished = false

function T.log(text)
	g_logger.info('[RWALL] ' .. text)
end
function T.check(ok, text)
	if ok then
		T.passed = T.passed + 1
	else
		T.failed = T.failed + 1
	end
	T.log((ok and 'PASS ' or 'FAIL ') .. text)
	return ok
end

T.dir = g_resources.getWorkDir() .. 'mods/lunaris_rewardwall_test/'
local cfg = {}
do
	local file = io.open(T.dir .. 'creds.txt', 'rb')
	if file then
		local lines = {}
		for line in file:lines() do
			lines[#lines + 1] = (line:gsub('\r$', ''))
		end
		file:close()
		cfg = { email = lines[1], password = lines[2], character = lines[3] }
	end
end
T.active = cfg.character ~= nil and cfg.character ~= ''

-- ------------------------------------------------------------------ the steps, the runner's real input
function T.waitFor(test, seconds, done)
	local tries = math.floor(seconds * 10)
	local function step()
		local ok, result = pcall(test)
		ok = ok and result
		if ok or tries <= 0 then
			done(ok and true or false)
			return
		end
		tries = tries - 1
		scheduleEvent(step, 100)
	end
	step()
end

local steps, current = {}, 0
function T.finish()
	if finished then
		return
	end
	finished = true
	T.log(string.format('DONE %d passed, %d failed', T.passed, T.failed))
end
function T.nextStep()
	current = current + 1
	local s = steps[current]
	if not s then
		T.finish()
		return
	end
	scheduleEvent(function()
		local ok, err = pcall(s)
		if not ok then
			T.check(false, 'step ' .. current .. ' stopped: ' .. tostring(err))
			T.finish()
		end
	end, 150)
end
function T.add(fn)
	steps[#steps + 1] = fn
end

local requests = 0
local function acked(n)
	local f = io.open(T.dir .. 'ack.txt', 'rb')
	if not f then
		return false
	end
	local text = f:read('*a') or ''
	f:close()
	return tonumber(text:match('^%s*(%d+)')) == n
end
function T.request(action, args, done, seconds)
	requests = requests + 1
	local n = requests
	T.log('DO ' .. n .. ' ' .. action .. (args and args ~= '' and (' ' .. args) or ''))
	T.waitFor(function() return acked(n) end, seconds or 30, function(ok)
		done(ok)
	end)
end
local function density()
	return g_window.getDisplayDensity and g_window.getDisplayDensity() or 1
end
function T.middle(widget)
	local r = widget:getRect()
	local d = density()
	return string.format('%d %d', math.floor((r.x + r.width / 2) * d), math.floor((r.y + r.height / 2) * d))
end
function T.point(x, y)
	local d = density()
	return string.format('%d %d', math.floor(x * d), math.floor(y * d))
end

-- ------------------------------------------------------------------ what the server sent, what the wall shows
local data, opened = nil, nil -- onDailyReward's table; onOpenRewardWall's values
local scene = {} -- the server half's lines that came
local function controller()
	return rewardWallController or (modules.game_rewardwall and modules.game_rewardwall.rewardWallController)
end
local function wall()
	local c = controller()
	local ui = c and c.ui
	if ui and not ui:isDestroyed() and ui:isVisible() then
		return ui
	end
	return nil
end
local function find(id)
	local w = wall()
	return w and w:recursiveGetChildById(id)
end
local function norm(text)
	return (tostring(text or ''):gsub('%s+', ' '):gsub('^ ', ''):gsub(' $', ''))
end
local function isPremium()
	local p = g_game.getLocalPlayer()
	return p and p:isPremium()
end
local function jokers()
	return g_game.getLocalPlayer():getResourceBalance(ResourceTypes.DAILYREWARD_JOKERS)
end
local function instantAccesses()
	return g_game.getLocalPlayer():getResourceBalance(ResourceTypes.DAILYREWARD_STREAK)
end
local function streak()
	return opened and opened.dayStreakLevel or 0
end
local function taken()
	return opened and opened.wasDailyRewardTaken ~= 0
end

-- every widget of the info box that can hold words (the box itself and everything in it)
local function infoHolders()
	local box = find('infoPanel')
	local list = {}
	local function walk(w)
		list[#list + 1] = w
		for _, c in ipairs(w:getChildren()) do
			walk(c)
		end
	end
	if box then
		walk(box)
	end
	return list
end

-- ------------------------------------------------------------------ the words a player must see (real Tibia where known)
local function bonusActive(id)
	return streak() >= id and (id <= 3 or isPremium())
end
local function bonusText(k)
	local b = data.bonuses[k]
	local actives = {}
	for _, x in ipairs(data.bonuses) do
		if bonusActive(x.id) then
			actives[#actives + 1] = x.name
		end
	end
	-- (playtest chat B, 2026-10-14, rewardwall2-look.diff: CipSoft's words from the owner's picture: "are Premium and" for
	-- a premium player's every bonus, no "Active bonuses" line while none is active)
	return b.name .. (bonusActive(b.id) and '' or ' (Locked)') .. '\n'
		.. 'This bonus is active if you ' .. ((isPremium() or b.id >= 4) and 'are Premium and ' or '') .. 'reached a reward streak of at least ' .. b.id .. '.'
		.. (#actives > 0 and ('\n\nActive bonuses: ' .. table.concat(actives, ', ') .. '.') or '')
end
local function dayLines(day)
	if day.redeemMode == 1 then
		-- (rewardwall2-look.diff: CipSoft's words, "Pick 10 items from the list. Among other items it contains: a health
		-- potion, an explosion rune, a thunderstorm rune"; the list's first three)
		local n = day.itemsToSelect
		local items = day.selectableItems or {}
		local names = {}
		for i = 1, math.min(3, #items) do
			-- (the server sends most names with their article, "a training sword": kept; one is added only where none is)
			local name = tostring(items[i].name):match('^%s*(.-)%s*$')
			if not name:match('^[Aa]n? ') then
				name = (name:match('^[aeiouAEIOU]') and 'an ' or 'a ') .. name
			end
			names[#names + 1] = name
		end
		local text = string.format('Pick %d %s from the list.', n, n == 1 and 'item' or 'items')
		if #names > 0 then
			text = text .. ' ' .. (#items > #names and 'Among other items it contains' or 'It contains') .. ': ' .. table.concat(names, ', ')
		end
		return text
	end
	local lines = {}
	for _, b in ipairs(day.bundleItems or {}) do
		if b.bundleType == 1 then
			lines[#lines + 1] = string.format('%d x %s', b.count, b.name)
		elseif b.bundleType == 2 then
			lines[#lines + 1] = string.format('%d %s', b.count, b.count == 1 and 'Prey Wildcard' or 'Prey Wildcards')
		elseif b.bundleType == 3 then
			lines[#lines + 1] = string.format('%d minutes of 50%% XP Boost', b.itemId)
		end
	end
	return table.concat(lines, '\n')
end
-- (chat D, 2026-10-15) the lines under the bonuses and the time left's words for each state the server half sets, as
-- CipSoft's 15.11 client words them (its client.en.qm: rewardwall_reward_streak_*; the owner's picture
-- grab-std-rewardwall-hover-timer.png shows the "missed" state's lines), never built the way the client builds them
local STATUS = {
	open = 'Claim your daily reward before server save.',
	taken = 'You already claimed your daily reward.',
	first = 'Claim your very first daily reward.\nThere are more waiting for you after each regular server save.',
	missed = "You did not claim your daily reward in time.\nIf you don't claim your reward now, your streak will be reset.",
	protected = "You did not claim your daily reward in time.\nThe streak will continue even if you don't claim the reward now.",
	expired = 'You did not claim your daily reward in time.\nToo bad, you do not have enough Daily Reward Jokers.',
}
-- the coloured part of each (CipSoft's red2 and green1)
local STATUS_COLOUR = {
	missed = '{streak will be reset, #D33C3C}',
	protected = '{The streak will continue, #44AD25}',
}
local HURRY = 'Hurry! Claim your daily reward at latest in %dh %dmin (before the next regular server save) to raise your reward streak by one.'
local RAISE = '\nRaise your reward streak to benefit from bonuses in resting areas.'
local TIMER = {
	taken = 'Congratulations! You claimed your daily reward in time. Come back after the next regular server save for more rewards.' .. RAISE,
	first = 'Welcome to the Reward Wall! Here you can collect your daily reward every day after regular server save. Go on and collect your very first daily reward right now.' .. RAISE,
	missed = HURRY .. '\nTo prevent a reset of your reward streak, 1 Daily Reward Joker will be used.' .. RAISE,
	protected = HURRY .. '\nTo prevent a reset of your reward streak, 1 Daily Reward Joker will be used.' .. RAISE,
	expired = 'Oh no! You are too late! You did not claim your daily reward before server save. Your reward streak will be reset to 1 as you do not have at least 1 Daily Reward Joker to keep the streak going.' .. RAISE,
}
-- the jokers the server half gives the character in each state (shown beside the timer and in the footer)
local JOKERS = { open = 2, taken = 2, first = 0, missed = 1, protected = 2, expired = 0 }

local COLLECTED = 'You have already collected this daily reward.\nThe daily rewards follow a specific cycle where each day you claim it, you get another reward. The cycle repeats after 7 claimed rewards. You will be able to claim this daily reward again as soon as you have reached this position in the next cycle.'
local LOCKED = 'This daily reward is still locked.\nFirst collect the previous daily rewards of this cycle.'
local function statusText(i)
	local day = opened.dayStreakDay
	if i <= day then
		return COLLECTED
	elseif i == day + 1 then
		if taken() then
			return 'You already claimed your daily reward.\nYou can claim this one after the next server save.'
		end
		if opened.bonusShrine == 1 then
			return 'The daily reward can be claimed now.'
		end
		return 'The daily reward can be claimed now.\nIf you claim this reward now, it will cost you one Instant Reward Access.\nGet your daily reward for free by visiting a reward shrine.'
	end
	return LOCKED
end
local function streakText()
	return string.format("Your reward streak: %d.\nClaim your daily reward once between two server saves to raise it by one. With a streak of 2 or more you get bonuses inside resting areas: temples, depots, houses and the Adventurers' Guild. Free accounts get them up to a streak of 3.", streak())
end
-- the seconds left as the wall counts them (its timer's end)
local function secondsLeft()
	local value = taken() and opened.nextRewardTime or opened.timeLeft
	return math.max(0, (value or 0) - os.time())
end
-- (rewardwall2-look.diff: CipSoft's words before a claim, "Hurry! Claim your daily reward at latest in 8h 40min ...")
-- `before`: the words with a minute more left (the hover came just before a minute ended, the check just after)
local function timerText(before)
	local left = secondsLeft() + (before and 60 or 0)
	local words = TIMER[T.phase] or (HURRY .. RAISE)
	return string.format(words, math.floor(left / 3600), math.floor(left % 3600 / 60))
end
local function jokerText()
	return string.format('Daily Reward Jokers: %d of 3.\nEach character gets one at the first server save of a month. When you claim your daily reward after missing server save cycles, one joker is used up for each, so your reward streak goes on.', jokers())
end

-- ------------------------------------------------------------------ one hover: move there, then read the box
-- what each target shows: { main = text } for the box's single text, { free = ..., premium = ... } for a reward's kind
local function expected(id)
	local k = tonumber(id:match('^bonusIcon(%d)$'))
	if k then
		-- (rewardwall2-look.diff) CipSoft's crown after "Premium", when the build has CipSoft's picture of it
		return { main = bonusText(k), crown = g_resources.fileExists('/images/lunaris/rewardwall/cip/pic-premium.png')
			and (isPremium() or data.bonuses[k].id >= 4) }
	end
	k = tonumber(id:match('^rewardButton(%d)$'))
	if k then
		return { free = 'Reward for Free Accounts:\n' .. dayLines(data.freeRewards[k]), premium = 'Reward for Premium Accounts:\n' .. dayLines(data.premiumRewards[k]) }
	end
	k = tonumber(id:match('^rewardGold(%d)$'))
	if k then
		return { main = statusText(k) }
	end
	if id == 'rewardStreakIcon' then
		return { main = streakText() }
	elseif id == 'timeLeft' then
		return { main = timerText(), mainBefore = timerText(true) }
	elseif id == 'restingAreaGold' then
		return { main = jokerText() }
	end
	return {}
end

-- the box's parts and their words: text and drawn text, as one line each
local function boxState()
	local parts = {}
	for _, w in ipairs(infoHolders()) do
		parts[#parts + 1] = { id = w:getId(), widget = w, text = norm(w:getText()), drawn = norm(w:getDrawText()) }
	end
	return parts
end
local function describe(parts)
	local out = {}
	for _, p in ipairs(parts) do
		if p.text ~= '' or p.drawn ~= '' then
			out[#out + 1] = string.format('%s text="%s" drawn="%s"', p.id, p.text:sub(1, 60), p.drawn:sub(1, 60))
		end
	end
	return #out > 0 and table.concat(out, ' | ') or 'nothing'
end

-- after a move onto `id`: the expected words are drawn, nothing else is drawn, and every part draws what it holds
local function checkHover(id, label)
	local want = expected(id)
	local parts = boxState()
	local drawn = {}
	local stale = {}
	for _, p in ipairs(parts) do
		if p.drawn ~= '' then
			drawn[#drawn + 1] = p.drawn
		end
		if p.drawn ~= p.text then
			stale[#stale + 1] = p.id
		end
	end
	-- the drawn texts must be exactly the wanted ones (in any part, in any order)
	local function drawsExactly(main)
		local wanted = {}
		for _, key in ipairs({ 'main', 'free', 'premium' }) do
			local text = key == 'main' and main or want[key]
			if text then
				wanted[#wanted + 1] = norm(text)
			end
		end
		if #drawn ~= #wanted then
			return false
		end
		local left = {}
		for _, w in ipairs(wanted) do
			left[w] = (left[w] or 0) + 1
		end
		for _, d in ipairs(drawn) do
			if not left[d] or left[d] == 0 then
				return false
			end
			left[d] = left[d] - 1
		end
		return true
	end
	local same = drawsExactly(want.main) or (want.mainBefore ~= nil and drawsExactly(want.mainBefore))
	T.check(#stale == 0, label .. ': every part of the info box draws the words it holds (stale: ' .. (#stale > 0 and table.concat(stale, ', ') or 'none') .. ')')
	T.check(same, label .. ': the box draws exactly the words for it (' .. describe(parts) .. ')')
	-- (playtest chat B, 2026-10-14: the first new words said "a a training sword": the server sends the article) no
	-- article twice, whatever the expected words say
	local doubled = {}
	for _, d in ipairs(drawn) do
		local twice = d:lower():match('%f[%a]an? an? ')
		if twice then
			doubled[#doubled + 1] = twice
		end
	end
	T.check(#doubled == 0, label .. ': no article twice (' .. (#doubled > 0 and table.concat(doubled, ', ') or 'none') .. ')')
	-- (rewardwall2-look.diff) CipSoft's crown after "Premium": shown on the words' second line where they name Premium,
	-- else not shown
	local box = find('infoPanel')
	local words = box and box:getChildById('main')
	local crown = box and box:recursiveGetChildById('crown')
	local crownShown = crown ~= nil and crown:isVisible()
	if want.crown then
		local placed = crownShown and words ~= nil and math.abs(crown:getY() - (words:getY() + words:getTextOffset().y + 13 + 1)) <= 1
			and crown:getX() > box:getX() + 100 and crown:getX() + crown:getWidth() < box:getX() + box:getWidth()
		T.check(placed, label .. ': the crown after "Premium" is shown on the second line'
			.. (crown and string.format(' (at %d,%d in the box at %d,%d)', crown:getX(), crown:getY(), box:getX(), box:getY()) or ' (none)'))
	elseif id:match('^bonusIcon') or crownShown then
		T.check(not crownShown, label .. ': no crown is shown')
	end
	-- the words stay inside the box (L50: measured in their own part; rewardwall2-look.diff: against the inside of the
	-- box's 2 px frame, since the words start 2 px left of its padding, where their first letter's own space ends)
	if box then
		local outside = {}
		local frame = box:getRect()
		local inner = { x = frame.x + 2, y = frame.y + 2, width = frame.width - 4, height = frame.height - 4 }
		for _, p in ipairs(parts) do
			if p.drawn ~= '' then
				local r = p.widget:getRect()
				local size = p.widget:getTextSize()
				local offset = p.widget:getTextOffset()
				local left, top = r.x + offset.x, r.y + offset.y
				local right = left + size.width
				local bottom = top + size.height
				if left < inner.x or top < inner.y or right > inner.x + inner.width or bottom > inner.y + inner.height then
					outside[#outside + 1] = string.format('%s (%d,%d to %d,%d in %d,%d to %d,%d)', p.id, left, top, right, bottom,
						inner.x, inner.y, inner.x + inner.width, inner.y + inner.height)
				end
			end
		end
		T.check(#outside == 0, label .. ': the words stay inside the info box (' .. (#outside > 0 and table.concat(outside, '; ') or 'yes') .. ')')
	end
end
local function checkEmpty(label)
	local parts = boxState()
	local any = false
	for _, p in ipairs(parts) do
		if p.drawn ~= '' or p.text ~= '' then
			any = true
		end
	end
	T.check(not any, label .. ': the info box draws nothing (' .. describe(parts) .. ')')
end

-- a spot with no hover text: the middle of the window's title (window coordinates)
local function neutralSpot()
	local w = wall()
	local r = w:getRect()
	return T.point(r.x + math.floor(r.width / 2), r.y + 8)
end

local function addHover(id, label)
	T.add(function()
		local target = find(id)
		if not T.check(target ~= nil and target:isVisible(), label .. ': the part is shown') then
			return T.nextStep()
		end
		T.request('move', T.middle(target), function(ok)
			if not ok then
				T.check(false, label .. ': the runner never moved the mouse')
				return T.nextStep()
			end
			-- (a moment for the hover, the HTML pass and a frame)
			-- (a moment for the hover, the HTML pass and a frame; isHovered() is no proof on an HTML window: OTClient's
			-- UIManager sets the hover state of what is under the mouse, then updateState(HoverState) without a value
			-- clears it again for the topmost one, uimanager.cpp; the box's words are the proof)
			scheduleEvent(function()
				checkHover(id, label)
				T.nextStep()
			end, 450)
		end)
	end)
	T.add(function()
		T.request('move', neutralSpot(), function()
			scheduleEvent(function()
				checkEmpty(label .. ', then away')
				T.nextStep()
			end, 450)
		end)
	end)
end

local function hoverTargets()
	local list = {}
	for k = 1, 6 do
		list[#list + 1] = { 'bonusIcon' .. k, 'bonus ' .. k }
	end
	for k = 1, 7 do
		list[#list + 1] = { 'rewardButton' .. k, 'reward ' .. k .. "'s kind" }
	end
	for k = 1, 7 do
		list[#list + 1] = { 'rewardGold' .. k, 'reward ' .. k .. "'s state" }
	end
	list[#list + 1] = { 'rewardStreakIcon', 'the streak' }
	list[#list + 1] = { 'timeLeft', 'the time left' }
	list[#list + 1] = { 'restingAreaGold', 'the jokers' }
	return list
end

-- the labels under the rewards: how many parts each holds (a new wall data must not add to them)
local function rewardRowParts()
	local counts = {}
	for k = 1, 7 do
		local w = find('rewardGold' .. k)
		counts[#counts + 1] = w and #w:getChildren() or -1
	end
	return table.concat(counts, ',')
end

local function button()
	local b = rootWidget:recursiveGetChildById('rewardWall')
	return b
end

-- a real click on the side button, then the wall with its data
local function addOpen(label)
	T.add(function()
		if wall() then
			return T.nextStep()
		end
		local b = button()
		if not T.check(b ~= nil and b:isVisible(), label .. ': the Reward Wall button is shown') then
			return T.finish()
		end
		opened = nil
		T.request('click', T.middle(b), function()
			T.waitFor(function() return wall() ~= nil and opened ~= nil and data ~= nil end, 8, function(ok)
				T.check(ok, label .. ': a click on the button opens the wall with the server\'s data')
				scheduleEvent(T.nextStep, 600)
			end)
		end)
	end)
end
local function addClose(label)
	T.add(function()
		local close = find('closeButton')
		if not close then
			T.check(false, label .. ': the Close button is shown')
			return T.nextStep()
		end
		T.request('click', T.middle(close), function()
			T.waitFor(function() return wall() == nil end, 5, function(ok)
				T.check(ok, label .. ': Close closes the wall')
				T.nextStep()
			end)
		end)
	end)
end

-- the boxes beside the bonuses and in the footer: the timer as time left, the status line, the premium line once
local function checkBoxes(label)
	local timer = find('timeLeft')
	local text = timer and norm(timer:getText()) or ''
	local left = secondsLeft()
	-- (rewardwall2-look.diff: two digits for the hours, as CipSoft's "08:40")
	local want = left <= 0 and 'Expired' or string.format('%02d:%02d', math.floor(left / 3600), math.floor(left % 3600 / 60))
	local wantBefore = string.format('%02d:%02d', math.floor((left + 60) / 3600), math.floor((left + 60) % 3600 / 60))
	T.check(text == want or text == wantBefore, label .. ': the timer shows the time left as hours:minutes (' .. text .. ', expected ' .. want .. ')')
	if timer then
		local size, rect = timer:getTextSize(), timer:getRect()
		T.check(size.width <= rect.width and size.height <= rect.height, string.format('%s: the timer\'s words fit its box (%dx%d in %dx%d)', label,
			size.width, size.height, rect.width, rect.height))
	end
	local status = find('streakWarning')
	-- (chat D, 2026-10-15) CipSoft's lines for the server half's state, their coloured part, and the jokers owned
	local statusWant = norm(STATUS[T.phase] or '?')
	T.check(status and norm(status:getText()) == statusWant and norm(status:getDrawText()) == statusWant,
		label .. ': the status lines under the bonuses ("' .. (status and norm(status:getText()) or '?') .. '", expected "' .. statusWant .. '")')
	if STATUS_COLOUR[T.phase] then
		local coloured = T.statusColoured or ''
		T.check(coloured:find(STATUS_COLOUR[T.phase], 1, true) ~= nil,
			label .. ': the status lines colour "' .. STATUS_COLOUR[T.phase] .. '" as CipSoft does ("' .. coloured .. '")')
	end
	if JOKERS[T.phase] then
		local shown = {}
		for _, id in ipairs({ 'restingAreaGold', 'footerGold1' }) do
			local box = find(id)
			local text = box and box.text and norm(box.text:getText()) or '?'
			if text ~= tostring(JOKERS[T.phase]) then
				shown[#shown + 1] = id .. ' ' .. text
			end
		end
		T.check(#shown == 0, string.format('%s: the jokers owned (%d) beside the timer and in the footer (wrong: %s)', label, JOKERS[T.phase],
			#shown > 0 and table.concat(shown, ', ') or 'none'))
	end
	-- the premium line is in the premium panel only
	local premiumLines = 0
	for _, id in ipairs({ 'streakWarning', 'premiumMessage' }) do
		local w = find(id)
		if w and norm(w:getText()):find('best possible rewards', 1, true) then
			premiumLines = premiumLines + 1
		end
	end
	T.check(premiumLines == 1, label .. ': the premium line shows once (' .. premiumLines .. ')')
	-- the bonuses lit are the active ones
	local wrong = {}
	for k = 1, 6 do
		local icon = find('bonusIcon' .. k)
		local want2 = bonusActive(data.bonuses[k].id)
		if icon and icon:isOn() ~= want2 then
			wrong[#wrong + 1] = k
		end
	end
	T.check(#wrong == 0, label .. ': only the active bonuses are lit (wrong: ' .. (#wrong > 0 and table.concat(wrong, ', ') or 'none') .. ')')
	-- the footer's buttons hold their words
	local squeezed = {}
	for _, id in ipairs({ 'closeButton', 'historyButton' }) do
		local b = find(id)
		if b then
			local size, inner = b:getTextSize(), b:getRect()
			if size.width > inner.width or size.height > inner.height or inner.width < 30 then
				squeezed[#squeezed + 1] = string.format('%s (%dx%d words in %dx%d)', id, size.width, size.height, inner.width, inner.height)
			end
		end
	end
	T.check(#squeezed == 0, label .. ': the footer buttons are big enough for their words (' .. (#squeezed > 0 and table.concat(squeezed, '; ') or 'yes') .. ')')
end

-- (playtest chat B, 2026-10-14, rewardwall2-look.diff; the owner: "reward wall still doesn't look like real tibia") the
-- wall as CipSoft's 15.11 client draws it: every part where the owner's Standard Client has it, measured on its picture
-- (window coordinates; deploy/PATCHES.md "The Reward Wall as CipSoft draws it"), within 1 px; the timer's words centred
-- in their box; the longest countdown fits it; every text inside its own part
local LAYOUT = {
	{ 'restingAreaPanel', 16, 29, 506, 126 }, { 'dailyRewardsPanel', 16, 165, 506, 133 }, { 'premiumStatus', 16, 308, 506, 51 },
	{ 'infoPanel', 16, 369, 506, 105 }, { 'footerPanel', 16, 486, 506, 20 },
	{ 'rewardStreakIcon', 23, 51, 66, 44 }, { 'timeLeft', 23, 97, 66, 20 }, { 'restingAreaGold', 23, 122, 66, 20 },
	{ 'premiumButton', 387, 315, 128, 37 }, { 'footerGold1', 16, 486, 26, 20 }, { 'footerGold2', 47, 486, 52, 20 },
	{ 'instantRewardButton', 101, 486, 26, 20 }, { 'historyButton', 431, 486, 43, 20 }, { 'closeButton', 479, 486, 43, 20 },
	-- (chat D, 2026-10-15) the status lines' box: two lines of letters from y 124 and 137, as on the owner's picture
	{ 'streakWarning', 94, 122, 421, 30 },
}
for k = 1, 6 do
	LAYOUT[#LAYOUT + 1] = { 'bonusIcon' .. k, 94 + 71 * (k - 1), 51, 66, 66 }
end
for k = 1, 7 do
	LAYOUT[#LAYOUT + 1] = { 'rewardButton' .. k, 23 + 71 * (k - 1), 187, 66, 66 }
	LAYOUT[#LAYOUT + 1] = { 'rewardGold' .. k, 23 + 71 * (k - 1), 258, 66, 20 }
end
local function checkLayout(label)
	local w = wall()
	if not T.check(w ~= nil, label .. ': the wall is open') then
		return
	end
	local base = w:getRect()
	T.check(math.abs(base.width - 538) <= 1 and math.abs(base.height - 522) <= 1,
		string.format('%s: the window is 538 x 522, as CipSoft\'s (%d x %d)', label, base.width, base.height))
	local root = rootWidget:getRect()
	T.check(base.x >= root.x and base.y >= root.y and base.x + base.width <= root.x + root.width and base.y + base.height <= root.y + root.height,
		string.format('%s: the window fits the screen (%d,%d %dx%d in %dx%d)', label, base.x, base.y, base.width, base.height, root.width, root.height))
	local off = {}
	for _, want in ipairs(LAYOUT) do
		local part = find(want[1])
		local r = part and part:getRect()
		if not r then
			off[#off + 1] = want[1] .. ' missing'
		elseif math.abs(r.x - base.x - want[2]) > 1 or math.abs(r.y - base.y - want[3]) > 1 or math.abs(r.width - want[4]) > 1 or math.abs(r.height - want[5]) > 1 then
			off[#off + 1] = string.format('%s at %d,%d %dx%d (CipSoft: %d,%d %dx%d)', want[1], r.x - base.x, r.y - base.y, r.width, r.height,
				want[2], want[3], want[4], want[5])
		end
	end
	T.check(#off == 0, label .. ': every part sits where CipSoft\'s does, within 1 px (' .. (#off > 0 and table.concat(off, '; ') or 'all ' .. #LAYOUT) .. ')')
	-- (chat D, 2026-10-15, button-words.diff) the words of the client-wide Button style where CipSoft's are: History's and
	-- Close's letters from y 493 of the window (the owner's picture; OTClient's text offset 0 2 drew them from 494)
	local words = {}
	for _, id in ipairs({ 'historyButton', 'closeButton' }) do
		local b = find(id)
		if b then
			local r, size, offset = b:getRect(), b:getTextSize(), b:getTextOffset()
			local top = r.y - base.y + math.floor((r.height - size.height) / 2) + offset.y
			if top ~= 493 then
				words[#words + 1] = string.format('%s from %d', id, top)
			end
		else
			words[#words + 1] = id .. ' missing'
		end
	end
	T.check(#words == 0, label .. ': the buttons\' words from y 493, as CipSoft\'s (' .. (#words > 0 and table.concat(words, '; ') or 'yes') .. ')')
	-- the timer's words centred in their box, and the longest countdown fits it
	local timer = find('timeLeft')
	if timer then
		local offset = timer:getTextOffset()
		T.check(timer:getTextAlign() == AlignCenter and math.abs(offset.x) <= 1 and math.abs(offset.y) <= 1,
			string.format('%s: the time left is centred in its box (align %d, offset %d,%d)', label, timer:getTextAlign(), offset.x, offset.y))
		local measure = g_ui.createWidget('UILabel', timer)
		measure:setFont(timer:getFont())
		local widest = 0
		for _, text in ipairs({ '23:59', '00:00', '08:48', '18:58', 'Expired' }) do
			measure:setText(text)
			widest = math.max(widest, measure:getTextSize().width)
		end
		measure:destroy()
		T.check(widest <= timer:getWidth() - 2, string.format('%s: the longest countdown fits its box (%d px in %d)', label, widest, timer:getWidth() - 2))
	end
	-- every text the wall draws stays inside its own part
	local spill = {}
	local function walk(widget)
		for _, child in ipairs(widget:getChildren()) do
			if child:isVisible() then
				if norm(child:getDrawText()) ~= '' then
					local r, size, offset = child:getRect(), child:getTextSize(), child:getTextOffset()
					if size.width > r.width - math.abs(offset.x) or size.height > r.height + 2 then
						spill[#spill + 1] = string.format('%s (%dx%d words in %dx%d)', child:getId(), size.width, size.height, r.width, r.height)
					end
				end
				walk(child)
			end
		end
	end
	walk(w)
	T.check(#spill == 0, label .. ': every text stays inside its part (' .. (#spill > 0 and table.concat(spill, '; ') or 'yes') .. ')')
end

-- the layout at a screen size: the client's window made that size, then checked, then given back its size
local function addLayout(width, height)
	T.add(function()
		T.size = T.size or g_window.getSize()
		g_window.resize({ width = width, height = height })
		scheduleEvent(function()
			checkLayout(string.format('open state at %dx%d', width, height))
			T.nextStep()
		end, 1200)
	end)
end
local function addSizeBack()
	T.add(function()
		if T.size then
			g_window.resize(T.size)
		end
		scheduleEvent(T.nextStep, 1200)
	end)
end

-- ------------------------------------------------------------------ the run
local function waitScene(word, seconds, label)
	T.add(function()
		T.waitFor(function() return scene[word] end, seconds, function(ok)
			T.check(ok, label)
			if not ok then
				return T.finish()
			end
			T.phase = word
			T.nextStep()
		end)
	end)
end

local function addRound(label)
	for _, target in ipairs(hoverTargets()) do
		addHover(target[1], label .. ' ' .. target[2])
	end
end

local function build()
	waitScene('open', 90, 'the server gave the character its open state ("[rw-scene] open")')
	addOpen('open state')
	T.add(function()
		T.first = rewardRowParts()
		checkBoxes('open state')
		checkEmpty('open state, before any move')
		T.nextStep()
	end)
	addLayout(1280, 800)
	addLayout(1020, 644)
	addSizeBack()
	addRound('open state:')
	-- the Instant Reward Access box: a click on today's reward (the wall was opened from the button, not a shrine)
	T.add(function()
		local current = find('rewardButton' .. (opened.dayStreakDay + 1))
		T.request('click', T.middle(current), function()
			scheduleEvent(function()
				local box
				for _, c in ipairs(rootWidget:getChildren()) do
					if c:isVisible() and c:getChildById('content') and c:getChildById('holder') then
						box = c
					end
				end
				local text = box and norm(box:getChildById('content'):getText()) or ''
				local want = norm(string.format('Remember! You can always collect your daily reward for free by visiting a reward shrine!\n\nYou currently own %dx Instant Reward Access. Do you really want to use one to claim your daily reward now?', instantAccesses()))
				T.check(text == want, 'the Instant Reward Access box names the real count ("' .. text:sub(1, 160) .. '")')
				local cancel = box and box:recursiveGetChildById('cancel')
				if cancel then
					T.request('click', T.middle(cancel), function()
						scheduleEvent(T.nextStep, 600)
					end)
				else
					T.nextStep()
				end
			end, 800)
		end)
	end)
	addOpen('the wall again after the box')
	addClose('open state')
	addOpen('open state, a second time')
	T.add(function()
		local again = rewardRowParts()
		T.check(again == T.first, 'opening the wall twice adds no labels under the rewards (' .. tostring(T.first) .. ' then ' .. again .. ')')
		T.nextStep()
	end)
	addClose('open state, the second wall')
	waitScene('taken', 150, 'the server marked today\'s reward collected ("[rw-scene] taken")')
	addOpen('taken state')
	T.add(function()
		checkBoxes('taken state')
		T.nextStep()
	end)
	for k = 1, 7 do
		addHover('rewardGold' .. k, 'taken state: reward ' .. k .. "'s state")
	end
	addHover('timeLeft', 'taken state: the time left')
	addHover('bonusIcon3', 'taken state: bonus 3')
	addClose('taken state')
	-- (chat D, 2026-10-15) the streak's states before a claim (the server half's "first", "missed", "protected",
	-- "expired"): the state byte as CipSoft's client numbers it (its DailyRewardStreakState: 1 expired, 2 running, 4
	-- never collected), CipSoft's lines under the bonuses and their colours, the jokers owned, the time left's words
	local STATE = { first = 4, missed = 2, protected = 2, expired = 1 }
	local NEXT = { first = 'missed', missed = 'protected', protected = 'expired', expired = 'shrine' }
	for _, word in ipairs({ 'first', 'missed', 'protected', 'expired' }) do
		waitScene(word, 90, 'the server set the state "' .. word .. '" ("[rw-scene] ' .. word .. '")')
		addOpen(word .. ' state')
		T.add(function()
			-- (the server half moves on after 30 s: checks made after that would read the next state's data)
			T.check(not scene[NEXT[word]], word .. ' state: checked before the server set the next one (' .. NEXT[word] .. ')')
			T.check(opened.streakState == STATE[word], string.format('%s state: the wall data carries the streak\'s state %d (%s)', word, STATE[word],
				tostring(opened.streakState)))
			checkBoxes(word .. ' state')
			T.nextStep()
		end)
		addHover('timeLeft', word .. ' state: the time left')
		addClose(word .. ' state')
	end
	-- (the reward wall chat, 2026-10-08) the wall opened from a reward shrine with day 7 open: a click on today's fixed
	-- reward claims it at once, with no Instant Reward Access box (the code before asked whether to spend one, though the
	-- claim it then sent was the shrine's); the server half checks the claim and that no access was spent
	waitScene('shrine', 150, 'the server opened the wall from a shrine ("[rw-scene] shrine")')
	T.add(function()
		T.waitFor(function()
			return wall() ~= nil and opened and opened.bonusShrine == 1
		end, 15, function(ok)
			T.check(ok, 'the wall is open, from a shrine (the wall data says so)')
			local current = ok and find('rewardButton' .. (opened.dayStreakDay + 1))
			if not current then
				return T.nextStep()
			end
			T.request('click', T.middle(current), function()
				scheduleEvent(function()
					local box
					for _, c in ipairs(rootWidget:getChildren()) do
						if c:isVisible() and c:getChildById('content') and c:getChildById('holder') then
							box = c
						end
					end
					T.check(box == nil, 'at a shrine, a click on today\'s fixed reward asks nothing (' .. (box and norm(box:getChildById('content'):getText()):sub(1, 80) or 'no box') .. ')')
					local cancel = box and box:recursiveGetChildById('cancel')
					if cancel then
						T.request('click', T.middle(cancel), function()
							scheduleEvent(T.nextStep, 600)
						end)
					else
						T.nextStep()
					end
				end, 800)
			end)
		end)
	end)
	addClose('shrine state')
	waitScene('done', 120, 'the server put the character back ("[rw-scene] done")')
	T.add(function()
		pcall(g_game.safeLogout)
		T.waitFor(function() return not g_game.isOnline() end, 15, function(ok)
			T.check(ok, 'the character logs out')
			T.nextStep()
		end)
	end)
end

-- ------------------------------------------------------------------ the login (by script: the wall is what is tested)
local function pickCharacter(tries)
	local screen = _G.LunarisScreen
	if screen and screen.showing and screen.showing('chars') then
		if not screen.choose(cfg.character) then
			T.check(false, 'character list: ' .. cfg.character .. ' is in it')
			return T.finish()
		end
		scheduleEvent(function()
			screen.find('chars', 'enterButton').onClick()
		end, 2000)
		return
	end
	if tries > 60 then
		T.check(false, 'the character list was shown')
		return T.finish()
	end
	scheduleEvent(function()
		pickCharacter(tries + 1)
	end, 500)
end
local function signIn(tries)
	local screen = _G.LunarisScreen
	if not (screen and screen.showing and screen.showing('login')) then
		if tries > 60 then
			T.check(false, 'the login screen was shown')
			return T.finish()
		end
		scheduleEvent(function()
			signIn(tries + 1)
		end, 500)
		return
	end
	screen.find('login', 'emailField'):setText(cfg.email)
	screen.find('login', 'passwordField'):setText(cfg.password)
	screen.find('login', 'loginButton').onClick()
	pickCharacter(0)
end

local started = false
local function onGameStart()
	if started then
		return
	end
	started = true
	T.log('NOTE entered the world')
	-- (chat D, 2026-10-15) the coloured parts the status lines are given (OTClient has no getter for a text's colours):
	-- what the wall's code hands to setColoredText, which draws it
	local c = controller()
	local status = c and c.ui and c.ui:recursiveGetChildById('streakWarning')
	if T.check(status ~= nil, 'the status lines\' part exists') then
		status.setColoredText = function(self, text, ...)
			T.statusColoured = text
			return UIWidget.setColoredText(self, text, ...)
		end
	end
	build()
	scheduleEvent(T.nextStep, 2000)
end
local handlers = {
	onGameStart = onGameStart,
	onDailyReward = function(d)
		data = d
	end,
	onOpenRewardWall = function(bonusShrine, nextRewardTime, dayStreakDay, wasDailyRewardTaken, errorMessage, tokens, timeLeft, dayStreakLevel, streakState)
		opened = { bonusShrine = bonusShrine, nextRewardTime = nextRewardTime, dayStreakDay = dayStreakDay, wasDailyRewardTaken = wasDailyRewardTaken,
			errorMessage = errorMessage, tokens = tokens, timeLeft = timeLeft, dayStreakLevel = dayStreakLevel, streakState = streakState }
		T.log(string.format('NOTE the wall data: shrine %s, next %s, day %s, taken %s, tokens %s, time left %s, streak %s, state %s', tostring(bonusShrine),
			tostring(nextRewardTime), tostring(dayStreakDay), tostring(wasDailyRewardTaken), tostring(tokens), tostring(timeLeft), tostring(dayStreakLevel),
			tostring(streakState)))
	end,
	onTextMessage = function(mode, message)
		local word = type(message) == 'string' and message:match('^%[rw%-scene%] (%a+)')
		if word then
			scene[word] = true
			T.log('NOTE the server said ' .. word)
		end
	end,
}

function T.init()
	if not T.active then
		return
	end
	T.log('NOTE the test is loaded')
	g_settings.set('autoReconnect', false)
	connect(g_game, handlers)
	scheduleEvent(function()
		signIn(0)
	end, 4000)
end

function T.terminate()
	disconnect(g_game, handlers)
end
