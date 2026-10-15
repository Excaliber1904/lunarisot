-- scratch probe (playtest chat B, B3): the Reward Wall opened offline with the Standard Client picture's state (day 1
-- open, streak 0, 1 joker, 0 Instant Reward Access, premium, 8:40 left), pictures at 1280x800 and 1020x644, and the
-- rects of its parts. Not shipped, not committed.
RwProbe = {}
local function log(t)
	g_logger.info('[RWPROBE] ' .. t)
end

local fake = {
	isPremium = function() return true end,
	getResourceBalance = function(_, kind)
		if kind == ResourceTypes.DAILYREWARD_JOKERS then return 1 end
		return 0
	end,
	getVocation = function() return 0 end,
}

local function pick(n)
	return { redeemMode = 1, itemsToSelect = n, selectableItems = { { itemId = 266, name = 'a health potion', weight = 2 }, { itemId = 3200, name = 'an explosion rune', weight = 1 }, { itemId = 3202, name = 'a thunderstorm rune', weight = 1 }, { itemId = 268, name = 'a mana potion', weight = 2 } }, bundleItems = {} }
end
local function prey(n)
	return { redeemMode = 2, itemsToSelect = 0, selectableItems = {}, bundleItems = { { bundleType = 2, itemId = 0, name = 'Prey Wildcard', count = n } } }
end
local function training(n)
	local names = { 'training sword', 'training axe', 'training club', 'training bow', 'training rod', 'training wand', 'training shield', 'training wraps' }
	local list = {}
	for i, name in ipairs(names) do list[i] = { itemId = 28539 + i, name = 'a ' .. name, weight = 10 } end
	return { redeemMode = 1, itemsToSelect = n, selectableItems = list, bundleItems = {} }
end
local function xp()
	return { redeemMode = 2, itemsToSelect = 0, selectableItems = {}, bundleItems = { { bundleType = 3, itemId = 30, name = 'XP Boost', count = 1 } } }
end
local DATA = {
	freeRewards = { pick(5), pick(5), prey(1), pick(5), prey(2), training(1), xp() },
	premiumRewards = { pick(10), pick(10), prey(2), pick(10), prey(3), training(2), xp() },
	bonuses = {
		{ id = 2, name = 'Allow Hit Point Regeneration' }, { id = 3, name = 'Allow Mana Regeneration' },
		{ id = 4, name = 'Stamina Regeneration' }, { id = 5, name = 'Double Hit Point Regeneration' },
		{ id = 6, name = 'Double Mana Regeneration' }, { id = 7, name = 'Soul Point Regeneration' },
	},
}

local function rectOf(w)
	local r = w:getRect()
	return string.format('%d,%d %dx%d', r.x, r.y, r.width, r.height)
end

local function dump(tag)
	local c = modules.game_rewardwall and modules.game_rewardwall.rewardWallController or rewardWallController
	local ui = c and c.ui
	if not ui then
		log(tag .. ' no ui')
		return
	end
	local base = ui:getRect()
	log(string.format('%s window %s', tag, rectOf(ui)))
	local function walk(w, depth)
		for _, child in ipairs(w:getChildren()) do
			if child:isVisible() then
				local r = child:getRect()
				local text = child:getText()
				local draw = child.getDrawText and child:getDrawText() or ''
				local ts = child:getTextSize()
				-- (chat D, 2026-10-15) the text colour and the opacity too
				local col = child:getColor()
				local colText = type(col) == 'table' and string.format('%d,%d,%d,%d', col.r or 0, col.g or 0, col.b or 0, col.a or 0) or tostring(col)
				log(string.format('%s %s%s [%s] %d,%d %dx%d text="%s" draw="%s" tsize=%dx%d align=%d off=%d,%d color=%s opacity=%.2f', tag, string.rep('  ', depth), child:getId(), child:getClassName(), r.x - base.x, r.y - base.y, r.width, r.height, text:gsub('\n', '|'), tostring(draw):gsub('\n', '|'), ts.width, ts.height, child:getTextAlign(), child:getTextOffset().x, child:getTextOffset().y, colText, child:getOpacity()))
				walk(child, depth + 1)
			end
		end
	end
	walk(ui, 0)
end

function RwProbe.run()
	local realPlayer, realSend, realHistory = g_game.getLocalPlayer, g_game.sendOpenRewardWall, g_game.requestOpenRewardHistory
	g_game.getLocalPlayer = function() return fake end
	g_game.sendOpenRewardWall = function() end
	g_game.requestOpenRewardHistory = function() end
	signalcall(g_game.onDailyReward, DATA)
	local left = 8 * 3600 + 40 * 60 + 30
	-- (chat D, 2026-10-15) the state CipSoft's client read from the server's packet then: running (2), 1 joker needed (the
	-- server sent its joker count there), with 1 joker owned
	signalcall(g_game.onOpenRewardWall, 0, os.time() + left + 86400, 0, 0, '', 1, os.time() + left, 0, 2)
	modules.game_rewardwall.show()
	local c = modules.game_rewardwall.rewardWallController
	local function hover(handler, id)
		return function() c[handler](c, { value = true, target = c.ui:recursiveGetChildById(id) }) end
	end
	local function unhover(handler, id)
		return function() c[handler](c, { value = false, target = c.ui:recursiveGetChildById(id) }) end
	end
	local steps = {
		function() g_window.resize({ width = 1280, height = 800 }) end,
		function() dump('size_1280'); g_app.doScreenshot('rwprobe_1280.png') end,
		hover('onhoverBonus', 'bonusIcon1'),
		function() dump('hover_bonus2'); g_app.doScreenshot('rwprobe_hover_bonus2.png') end,
		unhover('onhoverBonus', 'bonusIcon1'),
		hover('onhoverRewardType', 'rewardButton1'),
		function() dump('hover_day1'); g_app.doScreenshot('rwprobe_hover_day1.png') end,
		unhover('onhoverRewardType', 'rewardButton1'),
		hover('onhoverStatusPlayer', 'timeLeft'),
		function() dump('hover_timer'); g_app.doScreenshot('rwprobe_hover_timer.png') end,
		unhover('onhoverStatusPlayer', 'timeLeft'),
		function() dump('status2'); g_app.doScreenshot('rwprobe_status2.png') end,
		function() g_window.resize({ width = 1020, height = 644 }) end,
		function() dump('size_1020'); g_app.doScreenshot('rwprobe_1020.png') end,
		function()
			g_game.getLocalPlayer, g_game.sendOpenRewardWall, g_game.requestOpenRewardHistory = realPlayer, realSend, realHistory
			log('DONE')
		end,
	}
	local i = 0
	local function nextStep()
		i = i + 1
		if not steps[i] then return end
		scheduleEvent(function()
			local ok, err = pcall(steps[i])
			if not ok then log('ERROR step ' .. i .. ': ' .. tostring(err)) end
			nextStep()
		end, 1200)
	end
	nextStep()
end

function RwProbe.init()
	scheduleEvent(function()
		local ok, err = pcall(RwProbe.run)
		if not ok then
			log('ERROR ' .. tostring(err))
			log('DONE')
		end
	end, 4000)
end
