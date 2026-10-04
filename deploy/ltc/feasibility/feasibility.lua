-- LunarisOT Phase 4 feasibility run (test only, never shipped with LTC). Run by deploy/ltc/feasibility/run.ps1 together
-- with the server helper deploy/tests/p4_otc_helper.lua (same timeline, counted from the character's login).
-- It logs in through our login server like a player (credentials from a temporary creds.txt next to this file), picks
-- the character, enters the world and opens every game system the way OTClient's own UI does. For each step it records
-- which server answers (g_game signals) reached the client, takes a screenshot (feas_<nn>_<step>.png in the write
-- dir) and writes "[FEAS]" lines to otclient.log. Parse errors of server packets also land in otclient.log.
LunarisFeasibility = {}

local SIGNALS = {
	'onGameStart', 'onGameEnd', 'onLoginError', 'onConnectionError', 'onEditText', 'onEditList', 'onModalDialog',
	'onOpenNpcTrade', 'onPlayerGoods', 'onStoreInit', 'onParseStoreGetCategories', 'onParseStoreGetCoin',
	'onParseStoreCreateHome', 'onParseStoreCreateProducts', 'onParseStoreError', 'onResourcesBalanceChange',
	'onMarketEnter', 'onMarketBrowse', 'onPreyActive', 'onPreyInactive', 'onPreySelection', 'onPreyLocked',
	'onPreyFreeRerolls', 'onPreyTimeLeft', 'onPreyRerollPrice', 'onPreyListSelection', 'onPreyWildcardSelection',
	'onPreySelectionChangeMonster', 'onDestinyWheel', 'onOpenForge', 'onBrowseForgeHistory', 'onParseBestiaryRaces',
	'onParseBestiaryOverview', 'onUpdateBestiaryMonsterData', 'onUpdateBestiaryCharmsData', 'onParseSendBosstiary',
	'onParseCyclopediaCharacterInspection',
	'onParseBosstiarySlots', 'onParseCyclopediaCharacterGeneralStats', 'onParseCyclopediaCharacterCombatStats',
	'onCyclopediaCharacterRecentDeaths', 'onParseCyclopediaCharacterBadges', 'onParseItemDetail',
	'onProcessHighscores', 'onWeaponProficiency', 'onWeaponProficiencyExperience', 'onQuestLog', 'onQuestLine',
	'onOpenRewardWall', 'onDailyReward', 'onRewardHistory', 'onOpenOutfitWindow', 'onUpdateBlessDialog',
	'onOpenImbuementWindow', 'onImbuementItem', 'onCloseImbuementWindow', 'onDeath', 'onSpellCooldown',
	'onSpellGroupCooldown', 'onAttackingCreatureChange', 'onTalk', 'onTextMessage', 'onWalk', 'onTaskHuntingShopData',
	'onBountyTaskData', 'onWeeklyTaskData', 'onSupplyStashEnter', 'onQuestTracker', 'onUpdateQuestTracker',
	'onPartyMembersChange', 'onUnjustifiedPointsChange', 'onLootStats', 'onKillTracker', 'onBossCooldown',
	'onRestingAreaState', 'onTutorialHint', 'onInspectionState', 'onClientEvent', 'onMessageDialog',
}

local cfg, seen, results, handlers = {}, {}, {}, {}
local stepIndex, gameStarted = 0, false
local logTexts = false -- the server's text messages are logged during the helpers' steps

-- warning level: the client writes info lines out only when a warning follows, so they were lost when it crashed
local function log(text)
	g_logger.warning('[FEAS] ' .. text)
end

-- checks outside the timeline (login screen, client contents): logged and counted like the steps
local function extraCheck(name, ok, detail)
	results[#results + 1] = { name = name, ok = ok and true or false }
	log(string.format('%s %s: %s', ok and 'PASS' or 'FAIL', name, tostring(detail)))
end

local function count(name)
	return seen[name] or 0
end

local function copy(t)
	local c = {}
	for k, v in pairs(t) do
		c[k] = v
	end
	return c
end

local function shot(name)
	local file = string.format('feas_%02d_%s.png', stepIndex, name)
	pcall(g_app.doScreenshot, file)
	return file
end

local function module(name)
	return modules[name]
end

local function localPlayer()
	return g_game.getLocalPlayer()
end

local function findCreature(name)
	local player = localPlayer()
	if not player then
		return nil
	end
	for _, creature in ipairs(g_map.getSpectators(player:getPosition(), false)) do
		if creature:getName():lower() == name:lower() then
			return creature
		end
	end
	return nil
end

local function npcSay(text)
	g_game.talkChannel(MessageModes.NpcTo, 0, text)
end

-- steps: { at = seconds after entering the world, name, action, expect = { signals } or function(before) -> ok, detail }
local steps = {}
local function step(at, name, action, expect)
	steps[#steps + 1] = { at = at, name = name, action = action, expect = expect }
end

local walkFrom
step(4, 'in_world', function() end, function()
	local p = localPlayer()
	if not p then
		return false, 'no local player'
	end
	local pos = p:getPosition()
	return true, string.format('%s at %d,%d,%d, level %d', p:getName(), pos.x, pos.y, pos.z, p:getLevel())
end)
step(10, 'walk', function()
	walkFrom = localPlayer():getPosition()
	-- a free neighbour tile (the temple NPC wanders: Quentin once stood north of the character)
	local ways = { { Directions.North, Directions.South, 0, -1 }, { Directions.East, Directions.West, 1, 0 }, { Directions.South, Directions.North, 0, 1 }, { Directions.West, Directions.East, -1, 0 } }
	local there, back = Directions.North, Directions.South
	for _, w in ipairs(ways) do
		local tile = g_map.getTile({ x = walkFrom.x + w[3], y = walkFrom.y + w[4], z = walkFrom.z })
		if tile and tile:isWalkable() then
			there, back = w[1], w[2]
			break
		end
	end
	g_game.walk(there)
	scheduleEvent(function()
		g_game.walk(back)
	end, 1500)
end, function()
	local p = localPlayer():getPosition()
	return walkFrom ~= nil and (p.x == walkFrom.x and p.y == walkFrom.y), string.format('walked north and back (onWalk %d)', count('onWalk'))
end)
step(16, 'spell', function()
	g_game.talk('utani hur')
end, { 'onSpellCooldown', 'onSpellGroupCooldown' })
step(22, 'serverinfo', function()
	g_game.talk('!serverinfo')
end, { 'onEditText' })
step(28, 'commands', function()
	g_game.talk('!commands')
end, { 'onEditText' })
step(34, 'events', function()
	g_game.talk('!events')
end, { 'onEditText' })
step(40, 'store', function()
	module('game_store').toggle()
end, { 'onStoreInit', 'onParseStoreGetCategories', 'onParseStoreGetCoin', 'onParseStoreCreateHome' })
step(48, 'prey', function()
	pcall(module('game_store').toggle)
	module('game_prey').toggle()
end, function(before)
	local n = 0
	for _, s in ipairs({ 'onPreyActive', 'onPreyInactive', 'onPreySelection', 'onPreyLocked', 'onPreyRerollPrice', 'onPreyListSelection', 'onPreyWildcardSelection' }) do
		n = n + count(s)
	end
	return n > 0, string.format('%d prey messages since login', n)
end)
step(54, 'wheel', function()
	pcall(module('game_prey').toggle)
	module('game_wheel').toggle()
end, function(before)
	-- our own Wheel of Destiny window (D52; OTClient's module is under a licence we never use): the button asks the
	-- server, and the window opens with its answer (a level 100 Elite Knight: 50 points from levels)
	local wheel = module('game_wheel')
	local st = wheel and wheel.get and wheel.get()
	local w = st and st.server
	if not (wheel and wheel.isShown and wheel.isShown()) or not w then
		local n = count('onDestinyWheel') - (before.onDestinyWheel or 0)
		return false, string.format('the window is not shown (onDestinyWheel x%d)', n)
	end
	local spent = 0
	for i = 1, 36 do
		spent = spent + (w.slots[i] or 0)
	end
	return st.mode == 'live' and w.canUse and w.vocation == 1 and w.points == 50,
		string.format('the window is shown (%s): knight %s, %d points from levels, %d spent, %d gems', tostring(st.mode), tostring(w.vocation == 1), w.points or 0, spent, #(w.gems or {}))
end)
-- the server helper opens the forge at 61 (player:openForge) with 60 dust. Then, as a player does: an item picture of
-- the window is clicked with the left button (the client closed at such a click: deploy/ltc/fixes/item-click-no-
-- position.diff) and the window's Convert Dust makes 3 slivers (one real forge action; the helper checks them at 65 and
-- puts the dust back)
local forgeStep = {}
step(60, 'forge', function()
	pcall(module('game_wheel').hide)
	forgeStep = {}
	scheduleEvent(function()
		local forge = module('game_forge') and module('game_forge').ForgeController
		if not (forge and forge.ui and not forge.ui:isDestroyed() and forge.ui:isVisible()) then
			forgeStep.problem = 'no forge window'
			return
		end
		forge:toggleConversionMenu()
		scheduleEvent(function()
			local picture
			local function walk(w)
				for _, child in ipairs(w:getChildren()) do
					if picture then
						return
					end
					if child:isVisible() then
						if child:getClassName() == 'UIItem' and child:getItem() then
							picture = child
							return
						end
						walk(child)
					end
				end
			end
			walk(forge.ui)
			if picture then
				local r = picture:getRect()
				local pos = { x = r.x + math.floor(r.width / 2), y = r.y + math.floor(r.height / 2) }
				forgeStep.picture = picture:getItem():getId()
				if picture.onMousePress then
					pcall(picture.onMousePress, picture, pos, MouseLeftButton)
				end
				local ok, err = pcall(picture.onMouseRelease, picture, pos, MouseLeftButton)
				forgeStep.clicked = ok
				forgeStep.problem = not ok and ('click: ' .. tostring(err)) or nil
			else
				forgeStep.problem = 'no item picture in the window'
			end
			forgeStep.slivers = localPlayer():getResourceBalance(ResourceTypes.FORGE_SLIVER)
			forge.conversion.toggle(2)
		end, 600)
	end, 2200)
end, function(before)
	local opened = count('onOpenForge') - (before.onOpenForge or 0)
	local forge = module('game_forge') and module('game_forge').ForgeController
	local shown = forge and forge.ui and not forge.ui:isDestroyed() and forge.ui:isVisible() or false
	local made = forgeStep.slivers and (localPlayer():getResourceBalance(ResourceTypes.FORGE_SLIVER) - forgeStep.slivers) or -1
	return opened > 0 and forgeStep.clicked == true and shown and made == 3, string.format(
		'forge opened x%d; item %s clicked (left button), the window %s; Convert Dust made %d slivers%s', opened,
		tostring(forgeStep.picture), shown and 'still open' or 'gone', made, forgeStep.problem and ('; ' .. forgeStep.problem) or '')
end)
local function cyclopedia(tab)
	return function()
		module('game_cyclopedia').Cyclopedia.openTab(tab)
	end
end
step(66, 'cyclopedia_items', cyclopedia('items'), function()
	return true, 'tab opened (no server request)'
end)
step(72, 'bestiary', cyclopedia('bestiary'), { 'onParseBestiaryRaces', 'onParseBestiaryOverview' })
step(78, 'charms', cyclopedia('charms'), { 'onUpdateBestiaryCharmsData' })
step(84, 'bosstiary', cyclopedia('bosstiary'), { 'onParseSendBosstiary' })
-- the Character page shows the server's own description lines (loyalty title, prey, outfit...) instead of OTClient's
-- "?" placeholders (deploy/ltc/fixes/cyclopedia-character-details.diff)
step(90, 'character', cyclopedia('character'), function(before)
	local n = count('onParseCyclopediaCharacterInspection') - (before.onParseCyclopediaCharacterInspection or 0)
	local ok, lines = pcall(function()
		local texts = {}
		-- (the page's widgets are locals of the Cyclopedia: found by their ids)
		local details = rootWidget:recursiveGetChildById('InfoBase'):recursiveGetChildById('DetailsBase'):getChildById('List')
		for _, child in ipairs(details:getChildren()) do
			if child:getText() ~= '' then
				texts[#texts + 1] = child:getText()
			end
		end
		return texts
	end)
	lines = ok and lines or {}
	local placeholders = 0
	for _, line in ipairs(lines) do
		if line:find(': %?$') then
			placeholders = placeholders + 1
		end
	end
	return n > 0 and #lines >= 2 and placeholders == 0, string.format('server details x%d, %d lines, %d "?" (%s)', n, #lines, placeholders, table.concat(lines, ' | '))
end)
step(96, 'houses', cyclopedia('houses'), function()
	return true, 'see the screenshot (house list)'
end)
step(102, 'highscores', function()
	pcall(function()
		module('game_cyclopedia').toggle()
	end)
	module('game_highscore').toggle()
end, { 'onProcessHighscores' })
step(108, 'proficiency', function()
	pcall(module('game_highscore').toggle)
	module('game_proficiency').toggle()
end, { 'onWeaponProficiency' })
step(114, 'questlog', function()
	pcall(module('game_proficiency').toggle)
	module('game_questlog').show()
end, { 'onQuestLog' })
step(120, 'daily_reward', function()
	module('game_rewardwall').toggle()
end, { 'onOpenRewardWall', 'onDailyReward' })
step(126, 'outfit', function()
	pcall(module('game_rewardwall').toggle)
	g_game.requestOutfit()
end, { 'onOpenOutfitWindow' })
step(132, 'blessings', function()
	module('game_blessing').toggle()
end, { 'onUpdateBlessDialog' })
step(138, 'market', function()
	pcall(module('game_blessing').toggle)
	-- the server helper opens the market now (player:openMarket)
end, { 'onMarketEnter' })
-- one buy offer of 19 pieces at 1 gold, made the way a player does it (first category, first item, Buy, price, the
-- amount bar, Create): OTClient 4.1 read the amount from the "Amount: 19" label in the wrong number base, so 10 became 8
-- and an amount with an 8 or a 9 made no offer at all (upstream #1816, deploy/ltc/upstream). The server helper finds
-- the offer in the database at 147, then removes it and gives the gold back
local marketOfferSent, createOffer
step(144, 'market_offer', function()
	createOffer = g_game.createMarketOffer
	g_game.createMarketOffer = function(offerType, itemId, tier, amount, price, anonymous)
		marketOfferSent = { offerType = offerType, itemId = itemId, amount = amount, price = price }
		return createOffer(offerType, itemId, tier, amount, price, anonymous)
	end
	local market = module('game_market')
	local window = market.marketWindow
	local categories = window.contentPanel.category
	categories:focusChild(categories:getFirstChild())
	local items = window:recursiveGetChildById('itemList')
	items:focusChild(items:getFirstChild())
	local buy = window:recursiveGetChildById('createOfferBuy')
	market.changeOfferType(buy, false)
	window:recursiveGetChildById('piecePriceCreate'):setText('1')
	window:recursiveGetChildById('amountCreateScrollBar'):setValue(19)
	market.createMarketOffer()
end, function()
	local sent = marketOfferSent
	if createOffer then
		g_game.createMarketOffer = createOffer
	end
	if not sent then
		return false, 'no offer was sent (the client refused the amount)'
	end
	return sent.offerType == 0 and sent.amount == 19 and sent.price == 1,
		string.format('sent a %s offer: item %d, %d pieces at %d gold', sent.offerType == 0 and 'buy' or 'sell', sent.itemId, sent.amount, sent.price)
end)
step(150, 'imbuing', function()
	pcall(module('game_market').toggle)
	-- the server helper opens the imbuing window now
end, { 'onOpenImbuementWindow' })
step(156, 'house_list', function()
	-- the server helper sends a house guest list now
end, { 'onEditList' })
step(162, 'welcome_window', function()
	-- the server helper shows LunarisOT's welcome window now (a modal window)
end, { 'onModalDialog' })
step(170, 'npc_trade', function()
	-- the helper put us next to an NPC with a shop at 166
	g_game.talk('hi')
	scheduleEvent(function()
		npcSay('trade')
	end, 2000)
end, { 'onOpenNpcTrade' })
step(182, 'moon_hunts', function()
	-- the helper put us next to Orion at 178
	g_game.talk('hi')
	scheduleEvent(function()
		npcSay('hunt')
	end, 2000)
end, { 'onModalDialog' })
step(194, 'party', function()
	-- the helper put us outside the temple, Bot Tester 1 and a rat next to us at 190
	local friend = findCreature('Bot Tester 1')
	if friend then
		g_game.partyInvite(friend:getId())
	end
	-- right-click "Report Player" (modules/game_lunaris_report): offered for other players only; the window sends
	-- "!report <name>, <reason>". The words are caught here, not sent (the server's !report has its own tests)
	if modules.game_lunaris_report then
		local talk = g_game.talk
		local ok, err = pcall(function()
			local hooks = modules.game_interface.hookedMenuOptions.lunarisReport or {}
			local hook = hooks[tr('Report Player')]
			local offered = hook ~= nil and friend ~= nil and hook.condition(nil, nil, nil, friend) and not hook.condition(nil, nil, nil, localPlayer())
			local said
			g_game.talk = function(text)
				said = text
			end
			modules.game_lunaris_report.show('Bot Tester 1')
			modules.game_lunaris_report.send()
			g_game.talk = talk
			extraCheck('report_player', offered and said == '!report Bot Tester 1, Bot or cheating', string.format('menu for other players only: %s; sends: %s', tostring(offered), tostring(said)))
		end)
		g_game.talk = talk
		if not ok then
			extraCheck('report_player', false, 'error ' .. tostring(err))
		end
	end
	local rat = findCreature('Rat')	if rat then
		scheduleEvent(function()
			g_game.attack(rat)
		end, 1000)
	end
end, function()
	local friend = findCreature('Bot Tester 1')
	return friend ~= nil and count('onAttackingCreatureChange') > 0, string.format('Bot Tester 1 %s (shield %s), attacked the rat (attack changes %d)', friend and 'seen' or 'not seen', friend and tostring(friend:getShield()) or '-', count('onAttackingCreatureChange'))
end)
-- the Lunaris Client's helpers (only when the client has them), one at a time; the server helper sets up each case:
-- half the health at 197, no mana and 3 mana potions at 211, the ring taken off and a life ring in the backpack at 217
local function helpers()
	return modules.game_lunaris_helpers
end
local function noHelpers()
	return true, 'no helpers in this client (stock OTClient)'
end
step(200, 'helpers_heal', function()
	logTexts = true
	if helpers() then
		helpers().debugLog = true
		helpers().show()
		helpers().set('heal', { enabled = true, action = 'exura ico', percent = 90 })
	end
end, function(before)
	if not helpers() then
		return noHelpers()
	end
	local p = localPlayer()
	local casts = count('onSpellCooldown') - (before.onSpellCooldown or 0)
	return casts > 0, string.format('heal spells cast: %d, health now %d/%d', casts, p:getHealth(), p:getMaxHealth())
end)
step(206, 'helpers_haste', function()
	if helpers() then
		helpers().set('heal', { enabled = false })
		helpers().set('haste', { enabled = true, action = 'utani hur' })
	end
end, function()
	if not helpers() then
		return noHelpers()
	end
	local p = localPlayer()
	return p:hasState(PlayerStates.Haste), string.format('hasted: %s, in a protection zone: %s', tostring(p:hasState(PlayerStates.Haste)), tostring(p:hasState(PlayerStates.Pz)))
end)
step(212, 'helpers_mana', function()
	if helpers() then
		helpers().set('haste', { enabled = false })
		helpers().set('mana', { enabled = true, action = '268', percent = 30 })
	end
end, function()
	if not helpers() then
		return noHelpers()
	end
	local p = localPlayer()
	-- the server empties the mana at 211; a mana potion gives 75 or more
	return p:getMana() >= 50, string.format('mana now %d/%d (0 at T+205)', p:getMana(), p:getMaxMana())
end)
step(218, 'helpers_ring', function()
	if helpers() then
		helpers().set('mana', { enabled = false })
		helpers().set('ring', { enabled = true, itemId = 3052 })
	end
end, function()
	if not helpers() then
		return noHelpers()
	end
	local ring = localPlayer():getInventoryItem(InventorySlotFinger)
	-- a life ring (3052) becomes 3089 while worn
	return ring ~= nil and (ring:getId() == 3052 or ring:getId() == 3089), 'ring slot: ' .. (ring and tostring(ring:getId()) or 'empty')
end)
step(224, 'death', function()
	logTexts = false
	pcall(function()
		helpers().set('ring', { enabled = false })
		helpers().hide()
	end)
	-- the helper kills the character at 226 (with all blessings)
end, { 'onDeath' })
local function finish()	local pass, fail = 0, 0
	for _, r in ipairs(results) do
		if r.ok then
			pass = pass + 1
		else
			fail = fail + 1
		end
	end
	local all = {}
	for name, n in pairs(seen) do
		all[#all + 1] = name .. '=' .. n
	end
	table.sort(all)
	log('signals seen: ' .. table.concat(all, ', '))
	log(string.format('DONE %d passed, %d failed; screenshots in %s', pass, fail, g_resources.getWriteDir()))
end

local function runStep(i)
	local s = steps[i]
	if not s then
		return finish()
	end
	stepIndex = i
	local before = copy(seen)
	local ok, err = pcall(s.action)
	if not ok then
		log(string.format('step %s: action error %s', s.name, tostring(err)))
	end
	local nextAt = steps[i + 1] and steps[i + 1].at or s.at + 6
	scheduleEvent(function()
		local passed, detail
		if type(s.expect) == 'function' then
			local okCheck, a, b = pcall(s.expect, before)
			passed, detail = okCheck and a, okCheck and b or tostring(a)
		else
			local fired = {}
			for _, name in ipairs(s.expect) do
				local n = count(name) - (before[name] or 0)
				if n > 0 then
					fired[#fired + 1] = name .. ' x' .. n
				end
			end
			passed = #fired > 0
			detail = #fired > 0 and table.concat(fired, ', ') or ('none of ' .. table.concat(s.expect, ', '))
		end
		local file = shot(s.name)
		results[#results + 1] = { name = s.name, ok = passed }
		log(string.format('%s %s: %s (%s)', passed and 'PASS' or 'FAIL', s.name, tostring(detail), file))
		scheduleEvent(function()
			runStep(i + 1)
		end, math.max(500, (nextAt - s.at) * 1000 - 4500))
	end, 4500)
end

local function onGameStart()
	if gameStarted then
		return
	end
	gameStarted = true
	log('entered the world')
	-- the Helpers button players open the window with (only in the Lunaris Client)
	if modules.game_lunaris_helpers then
		scheduleEvent(function()
			extraCheck('helpers_button', rootWidget:recursiveGetChildById('lunarisHelpersButton') ~= nil, 'the Helpers button is on the screen')
		end, 2000)
	end
	scheduleEvent(function()
		runStep(1)
	end, steps[1].at * 1000)
end

local function pickCharacter(tries)
	local list = rootWidget:recursiveGetChildById('characters')
	if list and list:getChildCount() > 0 and list:isVisible() then
		local names = {}
		local wanted
		for _, child in ipairs(list:getChildren()) do
			names[#names + 1] = tostring(child.characterName)
			if child.characterName == cfg.character then
				wanted = child
			end
		end
		log(string.format('character list: %d (%s)', #names, table.concat(names, ', ')))
		if not wanted then
			log('FAIL character list: ' .. cfg.character .. ' not in it')
			return
		end
		list:focusChild(wanted)
		-- (the runner captures the list from Windows meanwhile: g_app.doScreenshot crashed the client while offline)
		scheduleEvent(function()
			_G.CharacterList.doLogin()
		end, 4000)
		return
	end
	if tries > 60 then
		log('FAIL character list: never shown')
		return
	end
	scheduleEvent(function()
		pickCharacter(tries + 1)
	end, 500)
end

function LunarisFeasibility.init()
	local text = g_resources.fileExists('/lunaris_feasibility/creds.txt') and g_resources.readFileContents('/lunaris_feasibility/creds.txt')
	if not text then
		return -- not a feasibility run
	end
	local lines = {}
	for line in text:gmatch('[^\r\n]+') do
		lines[#lines + 1] = line
	end
	cfg = { email = lines[1], password = lines[2], character = lines[3] }
	for _, name in ipairs(SIGNALS) do
		handlers[name] = function()
			seen[name] = (seen[name] or 0) + 1
		end
	end
	handlers.onTextMessage = function(mode, text)
		seen.onTextMessage = (seen.onTextMessage or 0) + 1
		if logTexts then
			log('server text: ' .. tostring(text))
		end
	end
	handlers.onGameStart = function()
		seen.onGameStart = (seen.onGameStart or 0) + 1
		onGameStart()
	end
	connect(g_game, handlers)
	log('start; write dir ' .. g_resources.getWriteDir())
	-- no developer tools for players (build-ltc.ps1 leaves out the Lua terminal, the interface editor, the HTML sample)
	local devTools = {}
	for _, name in ipairs({ 'client_terminal', 'dev_otui', 'game_htmlsample' }) do
		if g_modules.getModule(name) then
			devTools[#devTools + 1] = name
		end
	end
	extraCheck('no_dev_tools', #devTools == 0, #devTools == 0 and 'none of client_terminal, dev_otui, game_htmlsample' or table.concat(devTools, ', '))
	-- OTClient's engine statistics: no button in the top bar (owner 2026-10-02), the window still opens (Ctrl+Alt+D)
	pcall(function()
		local debugButton = rootWidget:recursiveGetChildById('debugInfoButton')
		local debugWindow = rootWidget:recursiveGetChildById('debugWindow')
		local opens, closes = false, false
		if modules.client_debug_info and debugWindow then
			modules.client_debug_info.toggle()
			opens = debugWindow:isVisible()
			modules.client_debug_info.toggle()
			closes = not debugWindow:isVisible()
		end
		extraCheck('debug_info', debugButton ~= nil and not debugButton:isVisible() and opens and closes, string.format('button shown %s; the window opens %s and closes %s',
			tostring(debugButton and debugButton:isVisible()), tostring(opens), tostring(closes)))
	end)
	scheduleEvent(function()
		local EnterGame = _G.EnterGame -- client_entergame is not sandboxed: its tables are globals
		-- (the client asks our login server for players online, the event schedule and the boosted creature by itself at
		-- start; asking again while those requests run crashed it, so the harness only logs in)
		scheduleEvent(function()
			-- the text fields directly: EnterGame.setAccountName/setPassword expect an encrypted value (saved settings) and
			-- g_crypt.decrypt crashes the client on plain text
			-- the login screen (deploy/ltc/fixes/login-news-hints.diff): our news and hints in the left panel, today's
			-- boosted creature and boss on the right (both stayed empty in OTClient 4.1)
			pcall(function()
				local title = rootWidget:recursiveGetChildById('showOffWindowText'):getText()
				local menu = modules.client_bottommenu
				local hint = menu and menu.lunarisHintWidget and menu.lunarisHintWidget:recursiveGetChildById('description'):getText() or ''
				extraCheck('login_hints', title ~= '' and title ~= 'Random Hint' and hint ~= '', string.format('"%s": %s', title, hint:sub(1, 90)))
				local boosted = rootWidget:recursiveGetChildById('boostedWindow')
				local creature = boosted:recursiveGetChildById('creature')
				local boss = boosted:recursiveGetChildById('boss')
				extraCheck('login_boosted', creature:isVisible() and boss:isVisible(), string.format('creature shown %s, boss shown %s, game files loaded %s',
					tostring(creature:isVisible()), tostring(boss:isVisible()), tostring(modules.game_things.isLoaded())))
			end)
			local layoutOk, layoutError = pcall(function()
				local menu = modules.client_bottommenu
				local boosted = rootWidget:recursiveGetChildById('boostedWindow')
				-- the login screen lines up (deploy/ltc/fixes/login-screen-look.diff; owner 2026-10-02: "make sure everything
				-- lines up properly and displays well"): the top bar and the bottom panels equally wide with a margin to the
				-- window's edges, the panels inside their row, every text inside its panel and no wider than its box (the
				-- boosted names stuck out of the panel), and the version line under the panels (it covered the Boosted panel).
				-- Then the two longest names of the game as today's boosted ones: two lines each, still inside.
				local function inside(inner, outer)
					local a, b = inner:getRect(), outer:getRect()
					return a.x >= b.x and a.y >= b.y and a.x + a.width <= b.x + b.width and a.y + a.height <= b.y + b.height
				end
				local function fits(label, outer)
					return inside(label, outer) and label:getHeight() > 0 and label:getTextSize().width <= label:getWidth()
				end
				local function where(label, outer)
					local a, b = label:getRect(), outer:getRect()
					return string.format('box %d,%d %dx%d in %d,%d %dx%d, text %d wide', a.x, a.y, a.width, a.height, b.x, b.y, b.width, b.height, label:getTextSize().width)
				end
				local problems = {}
				local function expect(ok, what)
					if not ok then
						problems[#problems + 1] = what
					end
				end
				local root = rootWidget:getRect()
				local topBar = rootWidget:recursiveGetChildById('topMenu'):getRect()
				local row = rootWidget:recursiveGetChildById('bottomMenu')
				local bottom = row:getRect()
				expect(topBar.x == bottom.x and topBar.width == bottom.width, 'the top bar and the bottom panels differ in width')
				expect(bottom.x > 0 and bottom.x + bottom.width < root.width, 'the bottom panels touch the window edge')
				for _, id in ipairs({ 'showOffWindow', 'eventsWindow', 'boostedWindow' }) do
					expect(inside(row:getChildById(id), row), id .. ' is outside the bottom row')
				end
				local function namesFit(when)
					for _, id in ipairs({ 'creatureName', 'bossName' }) do
						local label = boosted:recursiveGetChildById(id)
						expect(fits(label, label:getParent()) and label:getHeight() <= 30, string.format('%s: %s sticks out (%s; %s)', when, id, label:getText():gsub('\n', ' / '), where(label, label:getParent())))
					end
				end
				namesFit('today')
				-- (inside the news panel's own content: other windows have a "contentsPanel" too)
				local news = menu.lunarisHintWidget:recursiveGetChildById('description')
				expect(fits(news, menu.lunarisHintWidget), 'the news text is hidden or sticks out (' .. where(news, menu.lunarisHintWidget) .. ')')
				local version = rootWidget:recursiveGetChildById('clientVersionLabel'):getRect()
				expect(version.y >= bottom.y + bottom.height and version.x + version.width <= bottom.x + bottom.width, 'the version line is not under the panels')
				menu.setBoostedCreatureAndBoss({ creatureraceid = 2633, bossraceid = 1289 }) -- Rotrender Scourge of Azzilon, Soul of Dragonking Zyrtarch
				namesFit('longest names')
				extraCheck('login_layout', #problems == 0, #problems == 0 and string.format('top bar and panels %d px wide from x %d in a %d x %d window; texts inside; longest names: %s, %s',
					bottom.width, bottom.x, root.width, root.height, boosted:recursiveGetChildById('creatureName'):getText():gsub('\n', ' / '), (boosted:recursiveGetChildById('bossName'):getText():gsub('\n', ' / '))) or table.concat(problems, '; '))
			end)
			if not layoutOk then
				extraCheck('login_layout', false, 'error ' .. tostring(layoutError))
			end
			rootWidget:recursiveGetChildById('accountNameTextEdit'):setText(cfg.email)
			rootWidget:recursiveGetChildById('accountPasswordTextEdit'):setText(cfg.password)
			log('calling EnterGame.doLogin')
			EnterGame.doLogin()
			log('EnterGame.doLogin returned')
			pickCharacter(0)
		end, 6000)
	end, 3000)
end
