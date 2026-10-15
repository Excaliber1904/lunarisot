-- chat D (2026-10-15, part D2): the Exaltation Forge opened offline with the state of the owner's Standard Client
-- pictures (deploy\out\playtest-b\std-d2\forge-*.png: away from a forge, no dust, slivers, cores or gold, the dust
-- limit 100), each tab in turn, pictures at 1280 x 800 and 1020 x 644 and every part's place (lookcheck\README.md).
-- Run by probe-run.ps1 -Probe fgprobe; its log lines and pictures keep rwprobe's names, so side.ps1, diffmap.ps1 and
-- textcolor.ps1 read them with -Step.
FgProbe = {}
-- (game_forge is sandboxed: its globals live in modules.game_forge)
local function M() return modules.game_forge end
local function log(t)
	g_logger.info('[RWPROBE] ' .. t)
end

-- the local player: what the window reads, every other call answered with 0
-- (rich: the numbers change after the window is open, as in the forge suite: parts laid out once must follow them)
local rich = false
local fake = setmetatable({
	isPremium = function() return true end,
	getResourceBalance = function() return rich and 225 or 0 end,
	getTotalMoney = function() return rich and 20000000000 or 0 end,
	getPosition = function() return { x = 32369, y = 32241, z = 7 } end,
	getVocation = function() return 0 end,
}, { __index = function() return function() return 0 end end })

local function rectOf(w)
	local r = w:getRect()
	return string.format('%d,%d %dx%d', r.x, r.y, r.width, r.height)
end

local function dump(tag)
	local root = M().ForgeController and M().ForgeController.ui
	if not root then
		log(tag .. ' no ui')
		return
	end
	-- (the HTML document's root fills the screen: the window is its UIWindow child)
	local ui = root
	for _, child in ipairs(root:getChildren()) do
		if child:getClassName() == 'UIWindow' and child:isVisible() then
			ui = child
		end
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
				local col = child:getColor()
				local colText = type(col) == 'table' and string.format('%d,%d,%d,%d', col.r or 0, col.g or 0, col.b or 0, col.a or 0) or tostring(col)
				log(string.format('%s %s%s [%s] %d,%d %dx%d text="%s" draw="%s" tsize=%dx%d align=%d off=%d,%d color=%s', tag, string.rep('  ', depth),
					child:getId(), child:getClassName(), r.x - base.x, r.y - base.y, r.width, r.height, (text:gsub('\n', '|')),
					(tostring(draw):gsub('\n', '|')), ts.width, ts.height, child:getTextAlign(), child:getTextOffset().x, child:getTextOffset().y, colText))
				walk(child, depth + 1)
			end
		end
	end
	walk(ui, 0)
end

-- the forge message as our server sends it (data/modules/scripts/... forge; the numbers of the owner's pictures)
local DATA = {
	classPrices = {}, convergenceFusionPrices = {}, convergenceTransferPrices = {}, fusionGrades = {},
	normalDustFusion = 100, convergenceDustFusion = 130, normalDustTransfer = 100, convergenceDustTransfer = 160,
	fusionChanceBase = 50, fusionChanceImproved = 15, fusionReduceTierLoss = 50,
	dustPercent = 20, dustToSliver = 3, sliverToCore = 50, dustPercentUpgrade = 75, maxDustLevel = 100, maxDustCap = 225,
	hasConvergence = true,
}

function FgProbe.run()
	g_game.enableFeature(GameForgeConvergence)
	local realPlayer = g_game.getLocalPlayer
	local realRequest = g_game.openPortableForgeRequest
	local realExists
	g_game.getLocalPlayer = function() return fake end
	g_game.openPortableForgeRequest = function() end
	local shot = function(name)
		return function() dump(name); g_app.doScreenshot('rwprobe_' .. name .. '.png') end
	end
	local steps = {
		function() g_window.resize({ width = 1280, height = 800 }) end,
		function() M().forgeData(DATA); M().ForgeController:toggle() end,
		shot('size_1280'),
		shot('conversion'),
		-- (at the forge: our window shows the Fusion and Transfer pages there, CipSoft's everywhere; away from one ours shows D62's
		-- notice)
		function() M().ForgeController.forgeSession = { x = 32369, y = 32241, z = 7 }; M().ForgeController:updateRemote(); M().ForgeController:toggleFusionMenu() end,
		shot('fusion'),
		function() M().ForgeController:toggleTransferMenu() end,
		shot('transfer'),
		function() M().ForgeController:toggleHistoryMenu() end,
		shot('history'),
		function() M().ForgeController:toggleConversionMenu() end,
		-- (the Conversion page made again while the window is open, as the forge suite reaches it: from the Fusion page)
		function()
			rich = true
			M().ForgeController:updateResourceBalances()
			M().ForgeController:toggleFusionMenu()
		end,
		function() M().ForgeController:toggleConversionMenu() end,
		shot('rich'),
		function()
			rich = false
			M().ForgeController:updateResourceBalances()
		end,
		function() g_window.resize({ width = 1020, height = 644 }) end,
		shot('size_1020'),
		-- (a build without CipSoft's tab icons: the window built again while they look missing; OTClient's tab pictures)
		function()
			g_window.resize({ width = 1280, height = 800 })
			M().ForgeController:hide()
			realExists = g_resources.fileExists
			g_resources.fileExists = function(path)
				if tostring(path):find('/rewardwall/cip/icon%-') then return false end
				return realExists(path)
			end
			M().ForgeController:toggle()
		end,
		shot('fallback'),
		function() g_resources.fileExists = realExists end,
		function()
			g_game.getLocalPlayer, g_game.openPortableForgeRequest = realPlayer, realRequest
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

function FgProbe.init()
	scheduleEvent(function()
		local ok, err = pcall(FgProbe.run)
		if not ok then
			log('ERROR ' .. tostring(err))
			log('DONE')
		end
	end, 4000)
end
