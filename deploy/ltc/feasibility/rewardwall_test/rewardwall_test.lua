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
-- the Instant Reward Access box and the footer's buttons. Lines "[RWALL] PASS/FAIL ...", then "[RWALL] DONE <p> passed,
-- <f> failed".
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
	return b.name .. (bonusActive(b.id) and '' or ' (Locked)') .. '\n'
		.. 'This bonus is active if you ' .. (b.id >= 4 and 'are Premium and ' or '') .. 'reached a reward streak of at least ' .. b.id .. '.\n\n'
		.. 'Active bonuses: ' .. (#actives > 0 and table.concat(actives, ', ') or 'none') .. '.'
end
local function dayLines(day)
	if day.redeemMode == 1 then
		local training = #day.selectableItems > 0
		for _, it in ipairs(day.selectableItems) do
			if not tostring(it.name):find('training') then
				training = false
			end
		end
		local n = day.itemsToSelect
		if training then
			return string.format('Choose %d training %s.', n, n == 1 and 'weapon' or 'weapons')
		end
		return string.format('Choose %d runes or potions.', n)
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
local function timerText()
	if taken() then
		return 'The time left until the next server save.\nThen you can claim your next daily reward.'
	end
	return 'The time left until the next server save.\nClaim your daily reward before it to keep your reward streak going.'
end
local function jokerText()
	return string.format('Daily Reward Jokers: %d of 3.\nEach character gets one at the first server save of a month. When you claim your daily reward after missing server save cycles, one joker is used up for each, so your reward streak goes on.', jokers())
end

-- ------------------------------------------------------------------ one hover: move there, then read the box
-- what each target shows: { main = text } for the box's single text, { free = ..., premium = ... } for a reward's kind
local function expected(id)
	local k = tonumber(id:match('^bonusIcon(%d)$'))
	if k then
		return { main = bonusText(k) }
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
		return { main = timerText() }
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
	local wanted = {}
	for _, key in ipairs({ 'main', 'free', 'premium' }) do
		if want[key] then
			wanted[#wanted + 1] = norm(want[key])
		end
	end
	-- the drawn texts must be exactly the wanted ones (in any part, in any order)
	local same = #drawn == #wanted
	if same then
		local left = {}
		for _, w in ipairs(wanted) do
			left[w] = (left[w] or 0) + 1
		end
		for _, d in ipairs(drawn) do
			if not left[d] or left[d] == 0 then
				same = false
			else
				left[d] = left[d] - 1
			end
		end
	end
	T.check(#stale == 0, label .. ': every part of the info box draws the words it holds (stale: ' .. (#stale > 0 and table.concat(stale, ', ') or 'none') .. ')')
	T.check(same, label .. ': the box draws exactly the words for it (' .. describe(parts) .. ')')
	-- the words stay inside the box (L50: measured in their own part against the box's padding rect)
	local box = find('infoPanel')
	if box then
		local inner = box:getPaddingRect()
		local outside = {}
		for _, p in ipairs(parts) do
			if p.drawn ~= '' then
				local r = p.widget:getRect()
				local size = p.widget:getTextSize()
				local offset = p.widget:getTextOffset()
				local right = r.x + offset.x + size.width
				local bottom = r.y + offset.y + size.height
				if r.x < inner.x or r.y < inner.y or right > inner.x + inner.width or bottom > inner.y + inner.height then
					outside[#outside + 1] = string.format('%s (%d,%d to %d,%d in %d,%d to %d,%d)', p.id, r.x, r.y, right, bottom,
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
	local value = taken() and opened.nextRewardTime or opened.timeLeft
	local left = math.max(0, (value or 0) - os.time())
	local want = left <= 0 and 'Expired' or string.format('%d:%02d', math.floor(left / 3600), math.floor(left % 3600 / 60))
	local wantBefore = string.format('%d:%02d', math.floor((left + 60) / 3600), math.floor((left + 60) % 3600 / 60))
	T.check(text == want or text == wantBefore, label .. ': the timer shows the time left as hours:minutes (' .. text .. ', expected ' .. want .. ')')
	if timer then
		local size, rect = timer:getTextSize(), timer:getRect()
		T.check(size.width <= rect.width and size.height <= rect.height, string.format('%s: the timer\'s words fit its box (%dx%d in %dx%d)', label,
			size.width, size.height, rect.width, rect.height))
	end
	local status = find('streakWarning')
	local statusWant = taken() and 'You already claimed your daily reward.' or ''
	T.check(status and norm(status:getText()) == statusWant and norm(status:getDrawText()) == statusWant,
		label .. ': the status line under the bonuses ("' .. (status and norm(status:getText()) or '?') .. '", expected "' .. statusWant .. '")')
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

-- ------------------------------------------------------------------ the run
local function waitScene(word, seconds, label)
	T.add(function()
		T.waitFor(function() return scene[word] end, seconds, function(ok)
			T.check(ok, label)
			if not ok then
				return T.finish()
			end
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
	build()
	scheduleEvent(T.nextStep, 2000)
end
local handlers = {
	onGameStart = onGameStart,
	onDailyReward = function(d)
		data = d
	end,
	onOpenRewardWall = function(bonusShrine, nextRewardTime, dayStreakDay, wasDailyRewardTaken, errorMessage, tokens, timeLeft, dayStreakLevel)
		opened = { bonusShrine = bonusShrine, nextRewardTime = nextRewardTime, dayStreakDay = dayStreakDay, wasDailyRewardTaken = wasDailyRewardTaken,
			errorMessage = errorMessage, tokens = tokens, timeLeft = timeLeft, dayStreakLevel = dayStreakLevel }
		T.log(string.format('NOTE the wall data: shrine %s, next %s, day %s, taken %s, tokens %s, time left %s, streak %s', tostring(bonusShrine),
			tostring(nextRewardTime), tostring(dayStreakDay), tostring(wasDailyRewardTaken), tostring(tokens), tostring(timeLeft), tostring(dayStreakLevel)))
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
