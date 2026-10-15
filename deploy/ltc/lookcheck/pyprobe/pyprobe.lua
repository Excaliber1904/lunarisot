-- chat D (2026-10-15, part D2): the Prey window opened offline with the state of the owner's Standard Client pictures
-- (deploy\out\playtest-b\std-d2\prey-*.png: two slots choosing among nine creatures with a free list reroll, the third
-- slot locked, the reroll's price 1,200, no gold and no Prey Wildcards), pictures at 1280 x 800 and 1020 x 644 and every
-- part's place (lookcheck\README.md). Run by rwprobe-run.ps1 -Probe pyprobe; its log lines and pictures keep rwprobe's
-- names, so side.ps1, diffmap.ps1 and textcolor.ps1 read them with -Step.
PyProbe = {}
local function M() return modules.game_prey end
local function log(t)
	g_logger.info('[RWPROBE] ' .. t)
end

-- the local player: what the window reads, every other call answered with 0
local fake = setmetatable({
	isPremium = function() return true end,
	getResourceBalance = function() return 0 end,
	getTotalMoney = function() return 0 end,
}, { __index = function() return function() return 0 end end })

local function rectOf(w)
	local r = w:getRect()
	return string.format('%d,%d %dx%d', r.x, r.y, r.width, r.height)
end

local function window()
	local m = M()
	return m and (m.preyWindow or rawget(_G, 'preyWindow'))
end

local function dump(tag)
	local ui = window()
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
				local col = child:getColor()
				local colText = type(col) == 'table' and string.format('%d,%d,%d,%d', col.r or 0, col.g or 0, col.b or 0, col.a or 0) or tostring(col)
				local ts = child:getTextSize()
				log(string.format('%s %s%s [%s] %d,%d %dx%d text="%s" tsize=%dx%d align=%d off=%d,%d color=%s img=%s', tag, string.rep('  ', depth),
					child:getId(), child:getClassName(), r.x - base.x, r.y - base.y, r.width, r.height, (child:getText():gsub('\n', '|')),
					ts.width, ts.height, child:getTextAlign(), child:getTextOffset().x, child:getTextOffset().y, colText,
					tostring(child:getImageSource())))
				walk(child, depth + 1)
			end
		end
	end
	walk(ui, 0)
end

-- nine creatures for each choosing slot (looks only: the sprites are the server's, not measured)
local function creatures()
	local names, outfits = {}, {}
	for i, look in ipairs({ 21, 30, 69, 28, 75, 59, 46, 34, 26 }) do
		names[i] = 'creature ' .. i
		outfits[i] = { type = look, head = 0, body = 0, legs = 0, feet = 0, addons = 0 }
	end
	return names, outfits
end

function PyProbe.run()
	g_game.enableFeature(GamePrey)
	local realPlayer = g_game.getLocalPlayer
	local realRequest = g_game.preyRequest
	g_game.getLocalPlayer = function() return fake end
	g_game.preyRequest = function() end
	local shot = function(name)
		return function() dump(name); g_app.doScreenshot('rwprobe_' .. name .. '.png') end
	end
	local steps = {
		function() g_window.resize({ width = 1280, height = 800 }) end,
		function()
			local m = M()
			m.show()
			m.onPreyRerollPrice(1200)
			local names, outfits = creatures()
			m.onPreySelection(0, names, outfits, 0, 0, 0)
			m.onPreySelection(1, names, outfits, 0, 0, 0)
			m.onPreyLocked(2, 0, 0, 0)
			local w = window()
			if w then w:centerIn('parent') end
		end,
		shot('prey'),
		function() g_window.resize({ width = 1020, height = 644 }) end,
		function() local w = window(); if w then w:centerIn('parent') end end,
		shot('size_1020'),
		function()
			g_window.resize({ width = 1280, height = 800 })
			g_game.getLocalPlayer, g_game.preyRequest = realPlayer, realRequest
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
		end, 1500)
	end
	nextStep()
end

function PyProbe.init()
	scheduleEvent(function()
		local ok, err = pcall(PyProbe.run)
		if not ok then
			log('ERROR ' .. tostring(err))
			log('DONE')
		end
	end, 4000)
end
