-- Lunaris Client Helper 2 suite, client side (test only, never shipped). Run by deploy/ltc/feasibility/helper-run.ps1
-- together with the server helper deploy/tests/p4_helper_suite.lua (same seconds, counted from entering the world).
-- It logs in as "Bot Tester 9" (credentials from a temporary creds.txt), drives the Helper through its API (set,
-- setSlot, setAwayLimits, presenceTouch, the pause key) and checks what it did from its own action lines
-- ("[helpers] ...", debugLog) and the server's messages. Real keyboard and mouse are ignored during the run
-- (presenceTestMode), so someone using the computer meanwhile does not change the away times.
LunarisHelperSuite = {}

local cfg, results = {}, {}
local loginAt, started = nil, false
local actions, texts = {}, {}
local originalWarning

local function log(text)
	if originalWarning then
		originalWarning('[HELPER] ' .. text)
	else
		g_logger.warning('[HELPER] ' .. text)
	end
end

local function H()
	return modules.game_lunaris_helpers
end

local function now()
	return g_clock.millis()
end

local function since(seconds)
	return loginAt + seconds * 1000
end

-- the Helper's actions ("exura ico", "266", "attack Rat", "eat 3582"...) and the server's texts after a moment
local function count(list, pattern, fromSecond, toSecond)
	local n = 0
	for _, entry in ipairs(list) do
		if entry.at >= since(fromSecond) and (not toSecond or entry.at < since(toSecond)) and entry.text:find(pattern, 1, true) then
			n = n + 1
		end
	end
	return n
end

-- the server's messages in a window, each once (for a failed case's detail)
local function textsBetween(fromSecond, toSecond)
	local seen, list = {}, {}
	for _, entry in ipairs(texts) do
		if entry.at >= since(fromSecond) and entry.at < since(toSecond) and not seen[entry.text] then
			seen[entry.text] = true
			list[#list + 1] = '"' .. entry.text .. '"'
		end
	end
	return #list > 0 and table.concat(list, ', ') or 'none'
end

local function result(name, ok, detail)
	results[#results + 1] = { name = name, ok = ok and true or false }
	log(string.format('%s %s: %s', ok and 'PASS' or 'FAIL', name, tostring(detail)))
end

local plan = {}
local function at(seconds, fn)
	plan[#plan + 1] = { at = seconds, fn = fn }
end
local function check(seconds, name, fn)
	plan[#plan + 1] = {
		at = seconds,
		fn = function()
			local ok, passed, detail = pcall(fn)
			if not ok then
				result(name, false, 'error ' .. tostring(passed))
			else
				result(name, passed, detail)
			end
		end,
	}
end

-- every part off, all slots empty (the slots moved over at login are checked first)
local function offAll()
	local h = H()
	for i = 1, 6 do
		h.setSlot('heal', i, { on = false, kind = 'none', value = 0 })
		h.setSlot('caster', i, { on = false, kind = 'none', value = 0 })
	end
	for i = 1, 2 do
		h.setSlot('mana', i, { on = false, value = 0 })
	end
	h.set('haste', { enabled = false })
	h.set('ring', { enabled = false })
	for _, key in ipairs({ 'food', 'gold', 'skin', 'stake', 'training', 'caster' }) do
		h.set(key, { on = false })
	end
	h.set('target', { on = false, ignore = {} })
end

local function attacking()
	local creature = g_game.getAttackingCreature()
	return creature and creature:getName() or 'nobody'
end

-- the pause key as the player presses it (OTClient's key bindings sit on the root widget)
local function pressPauseKey()
	signalcall(rootWidget.onKeyDown, rootWidget, KeyH, KeyboardAltModifier)
end

-- a picture of the game screen (helper_<name>.png in the client's settings folder; the runner collects them)
local function shot(name)
	pcall(g_app.doScreenshot, 'helper_' .. name .. '.png')
end

-- ------------------------------------------------------------------------------------------- the timeline
at(5.5, function()
	shot('status_on')
end)
at(100, function()
	H().show('Healing')
end)
at(101, function()
	shot('window_healing')
	H().show('Caster')
end)
at(102, function()
	shot('window_caster')
	H().hide()
end)
at(157, function()
	shot('paused')
end)
check(3, 'migration', function()
	local s = H().get()
	local heal, mana = s.heal[1], s.mana[1]
	local key = g_game.getWorldName() .. '/' .. g_game.getCharacterName()
	local stored = (g_settings.getNode('lunaris_helper') or {})[key] ~= nil
	local old = (g_settings.getNode('lunaris_helpers') or {})['Bot Tester 9'] ~= nil
	local ok = heal.kind == 'spell' and heal.value == 'exura ico' and heal.percent == 90 and not heal.on
		and mana.value == 268 and mana.percent == 30 and mana.on
		and s.haste.words == 'utani hur' and not s.haste.on and s.ring.itemId == 3052 and not s.ring.on and stored and old
	return ok, string.format('heal %s %s %d%% %s; mana %d %d%% %s; haste %s; ring %d; saved as "%s" %s; old settings kept %s', heal.kind, tostring(heal.value), heal.percent, tostring(heal.on),
		mana.value, mana.percent, tostring(mana.on), s.haste.words, s.ring.itemId, key, tostring(stored), tostring(old))
end)

at(9, function()
	offAll()
	H().setSlot('heal', 1, { on = true, kind = 'item', value = 266, percent = 30 })
	H().setSlot('heal', 2, { on = true, kind = 'spell', value = 'exura ico', percent = 60 })
end)
check(12.8, 'heal_order_spell', function()
	-- (the server's seconds may run up to a second ahead of the client's: its 20% comes between 12 and 13.5 here)
	local spell, potion = count(actions, 'exura ico', 9, 12), count(actions, '266', 9, 12)
	return spell >= 1 and potion == 0, string.format('at 50%%: exura ico x%d (slot 2, below 60%%), health potion x%d (slot 1, below 30%%)', spell, potion)
end)
check(16.8, 'heal_order_potion', function()
	local potion = count(actions, '266', 12, 16.8)
	return potion >= 1, string.format('at 20%%: health potion x%d (slot 1 fits now)', potion)
end)

at(18.5, function()
	offAll()
	H().setSlot('mana', 1, { on = true, value = 268, percent = 30 })
end)
check(23.5, 'mana', function()
	local p = g_game.getLocalPlayer()
	local n = count(actions, '268', 18.5)
	return n >= 1 and p:getMana() >= 50, string.format('mana potion x%d, mana %d/%d', n, p:getMana(), p:getMaxMana())
end)

local expectedFood
at(26.5, function()
	offAll()
	local p = g_game.getLocalPlayer()
	for _, id in ipairs(H().HelperData.foods) do
		if p:getInventoryCount(id, 0) > 0 then
			expectedFood = id
			break
		end
	end
	H().set('food', { on = true })
end)
check(31.5, 'food', function()
	local p = g_game.getLocalPlayer()
	local n = expectedFood and count(actions, 'eat ' .. expectedFood, 26.5) or 0
	return n == 1, string.format('ate %s once (the first food carried in the server list): x%d; food time now %d s', tostring(expectedFood), n, p:getRegenerationTime())
end)

-- open the backpack, then the bag the server put in it, then change gold
at(35, function()
	offAll()
	local backpack = g_game.getLocalPlayer():getInventoryItem(InventorySlotBack)
	if backpack then
		g_game.open(backpack, nil)
	end
end)
at(37, function()
	for _, container in pairs(g_game.getContainers()) do
		for _, item in ipairs(container:getItems()) do
			if item:getId() == 2853 then
				g_game.open(item, container)
				return
			end
		end
	end
	log('gold: the bag was not found in an open container')
end)
at(39, function()
	H().set('gold', { on = true })
end)
check(44, 'gold', function()
	local up, down = count(actions, 'change 3031', 39), count(actions, 'change 3035', 39)
	H().set('gold', { on = false })
	local ok = up == 1 and down == 0
	return ok, string.format('100 gold changed x%d, the 37 platinum left alone (x%d)%s', up, down, ok and '' or ('; server: ' .. textsBetween(39, 44)))
end)

-- auto-target picks the minotaur next to the character; the server kills it; the corpse is skinned
at(46.5, function()
	offAll()
	H().set('skin', { on = true })
	H().set('target', { on = true, order = 'nearest', ignore = {} })
end)
check(48.6, 'target', function()
	local who = attacking()
	return who == 'Minotaur' and count(actions, 'attack Minotaur', 46.5) >= 1, 'attacking ' .. who
end)
check(54, 'skin', function()
	local n = count(actions, 'skin 5969', 49)
	return n == 1, string.format('obsidian knife on the minotaur corpse x%d', n)
end)

check(62.5, 'never_players_summons', function()
	local n = count(actions, 'attack ', 57)
	return n == 0 and attacking() == 'nobody', string.format('attacks since Bot Tester 1 and its summoned rat came: %d (attacking %s)', n, attacking())
end)

at(65, function()
	H().set('target', { on = true, ignore = { 'rat' } })
end)
check(70.5, 'ignore_and_others_fight', function()
	local n = count(actions, 'attack ', 65)
	return n == 0, string.format('attacks with "rat" ignored and the hurt cave rat next to Bot Tester 1: %d (attacking %s)', n, attacking())
end)
at(72, function()
	H().set('target', { ignore = {} })
end)
check(76, 'ignore_cleared', function()
	return attacking() == 'Rat', 'attacking ' .. attacking() .. ' (the rat, not the hurt cave rat)'
end)

at(80, function()
	offAll()
	H().set('target', { on = true })
	H().set('caster', { on = true, keepMana = 0, turn = true })
	H().setSlot('caster', 1, { on = true, kind = 'spell', value = 'exori', monsters = 1 })
	H().setSlot('caster', 2, { on = true, kind = 'item', value = 3191, monsters = 1 })
end)
check(87.5, 'caster', function()
	local spell, rune = count(actions, 'exori', 80, 87.5), count(actions, 'rune 3191', 80, 87.5)
	return spell >= 1 and rune >= 1, string.format('exori x%d, great fireball rune x%d', spell, rune)
end)
check(94, 'caster_player_in_area', function()
	local spell, rune = count(actions, 'exori', 90), count(actions, 'rune 3191', 90)
	return spell == 0 and rune == 0, string.format('with Bot Tester 1 inside the areas: exori x%d, rune x%d', spell, rune)
end)

at(98, function()
	offAll()
	H().set('haste', { enabled = true, action = 'utani hur' })
	H().set('target', { on = true })
end)
check(104, 'protection_zone', function()
	local p = g_game.getLocalPlayer()
	local haste, attack = count(actions, 'utani hur', 98), count(actions, 'attack ', 98)
	return p:hasState(PlayerStates.Pz) and haste == 0 and attack == 0, string.format('in a protection zone %s: haste x%d, attacks x%d', tostring(p:hasState(PlayerStates.Pz)), haste, attack)
end)

at(107, function()
	offAll()
	H().setSlot('heal', 1, { on = true, kind = 'spell', value = 'exura ico', percent = 90 })
end)
check(112, 'arena', function()
	local s = H().get()
	local n = count(actions, 'exura ico', 108)
	return s.inPvpZone and s.state == 'arena' and n == 0, string.format('in a PvP zone %s (state %s), heals x%d at half health', tostring(s.inPvpZone), s.state, n)
end)
check(118, 'arena_left', function()
	local s = H().get()
	local n = count(actions, 'exura ico', 114)
	return not s.inPvpZone and n >= 1, string.format('out of the PvP zone: heals x%d', n)
end)

-- the time away, shortened: 10 s for attacking, 20 s for everything
at(120, function()
	H().setAwayLimits(10, 20)
	H().presenceTouch()
	H().set('target', { on = true })
end)
check(126, 'away_present', function()
	return count(actions, 'attack ', 120) >= 1 and attacking() == 'Rat', 'attacking ' .. attacking() .. ' 6 s after the last input'
end)
check(133, 'away_attack_stops', function()
	local stop, attack, heal = count(actions, 'stop attacking', 129), count(actions, 'attack ', 131), count(actions, 'exura ico', 128)
	return stop >= 1 and attack == 0 and attacking() == 'nobody' and heal >= 1, string.format('13 s away: stopped attacking x%d, new attacks x%d, still healing x%d (state %s)', stop, attack, heal, H().get().state)
end)
check(145, 'away_all_stops', function()
	local heal = count(actions, 'exura ico', 141)
	return heal == 0, string.format('25 s away at 60%% health: heals x%d (state %s)', heal, H().get().state)
end)
at(146, function()
	H().presenceTouch()
end)
check(151, 'back_at_the_keyboard', function()
	local heal, attack = count(actions, 'exura ico', 146), count(actions, 'attack ', 146)
	return heal >= 1 and attack >= 1, string.format('after a key: heals x%d, attacks x%d', heal, attack)
end)
at(152, function()
	H().setAwayLimits(300, 900)
	H().presenceTouch()
end)

at(154, function()
	H().presenceTouch()
	pressPauseKey()
end)
check(159, 'pause_key', function()
	local s = H().get()
	local status = modules.game_interface.getMapPanel():recursiveGetChildById('helperStatus')
	local heal = count(actions, 'exura ico', 155)
	local text = status and status:getText() or '-'
	return s.paused and s.state == 'paused' and heal == 0 and text == 'Helper: Paused', string.format('%s pressed: state %s, status on the game screen "%s", heals x%d at 60%% health', 'Alt+H', s.state, text, heal)
end)
at(160, function()
	H().presenceTouch()
	pressPauseKey()
end)
check(165, 'resume_key', function()
	local s = H().get()
	return not s.paused and count(actions, 'exura ico', 160) >= 1, string.format('pressed again: state %s, heals x%d', s.state, count(actions, 'exura ico', 160))
end)

at(167, function()
	H().presenceTouch()
	H().set('target', { on = true })
end)
check(175, 'team_check_pauses_attacking', function()
	local stop, attack = count(actions, 'stop attacking', 169), count(actions, 'attack ', 171)
	return stop >= 1 and attack == 0 and attacking() == 'nobody' and count(texts, 'say !here', 168) >= 1, string.format('after the team check: stopped x%d, new attacks x%d, state %s', stop, attack, H().get().state)
end)
at(176, function()
	H().presenceTouch()
end)
check(181, 'team_check_back', function()
	return count(actions, 'attack ', 176) >= 1, string.format('after a key: attacks x%d (the Helper never says !here: %d)', count(actions, 'attack ', 176), count(actions, '!here', 0))
end)

at(185, function()
	H().presenceTouch()
	offAll()
	H().setSlot('heal', 1, { on = true, kind = 'spell', value = 'exura ico', percent = 90 })
end)
check(195, 'refusal_backoff', function()
	local casts, refusals = count(actions, 'exura ico', 186, 195), count(texts, 'Sorry, not possible.', 186, 195)
	return refusals >= 1 and casts >= 1 and casts <= 5, string.format('on a shared square: exura ico x%d in 9 s, "Sorry, not possible." x%d (every tick would be about 8)', casts, refusals)
end)

at(199, function()
	H().presenceTouch()
	offAll()
	H().set('training', { on = true, weapon = 28552 })
end)
check(227, 'training', function()
	local starts, gone = count(actions, 'train 28552', 199), count(texts, 'Your training weapon has disappeared.', 199)
	return starts >= 2 and gone >= 2, string.format('weapons started x%d, "disappeared" x%d', starts, gone)
end)

-- settings kept for the character and reconnect (the server kicks at 233 and, after 12 s away, at 258)
at(229, function()
	H().presenceTouch()
	offAll()
	H().setSlot('heal', 6, { on = false, kind = 'spell', value = 'exura', percent = 45 })
	g_settings.set('autoReconnect', true)
end)

-- containers the server opens again at login are the character's own: a bag with 100 gold (the server puts it in the
-- backpack at 229.5), open in a window of its own at the kick, then changed after the reconnect
local function windowOf(id)
	for _, container in pairs(g_game.getContainers()) do
		local item = container:getContainerItem()
		if item and item:getId() == id then
			return container
		end
	end
end
at(230, function()
	local backpack = g_game.getLocalPlayer():getInventoryItem(InventorySlotBack)
	if backpack and not windowOf(backpack:getId()) then
		g_game.open(backpack, nil)
	end
end)
at(231, function()
	for _, container in pairs(g_game.getContainers()) do
		for _, item in ipairs(container:getItems()) do
			if item:getId() == 2853 then
				g_game.open(item, nil)
				return
			end
		end
	end
	log('login gold: the bag was not found in an open container')
end)
at(238, function()
	H().set('gold', { on = true })
end)
check(242, 'login_containers', function()
	local up, bag = count(actions, 'change 3031', 238), windowOf(2853)
	H().set('gold', { on = false })
	local ok = up == 1 and bag ~= nil
	return ok, string.format('the bag opened again by the server at login: %s; its 100 gold changed x%d%s', bag and 'open' or 'not open', up, ok and '' or ('; server: ' .. textsBetween(238, 242)))
end)

check(244, 'reconnect_and_settings_kept', function()
	local s = g_game.isOnline() and H().get()
	local slot = s and s.heal[6]
	return s and slot.kind == 'spell' and slot.value == 'exura' and slot.percent == 45, string.format('online again %s; heal slot 6 %s %s %s%%', tostring(g_game.isOnline()), slot and slot.kind or '-', slot and tostring(slot.value) or '-', slot and tostring(slot.percent) or '-')
end)
at(244.5, function()
	H().setAwayLimits(10, 12)
end)
check(270, 'no_reconnect_when_away', function()
	return not g_game.isOnline(), 'online ' .. tostring(g_game.isOnline()) .. ' after the second kick (away 12 s and more)'
end)
at(271, function()
	g_settings.set('autoReconnect', false)
	H().setAwayLimits(300, 900)
	local pass, fail = 0, 0
	for _, r in ipairs(results) do
		if r.ok then
			pass = pass + 1
		else
			fail = fail + 1
		end
	end
	log(string.format('DONE %d passed, %d failed', pass, fail))
end)

-- ------------------------------------------------------------------------------------------- running it
local function runPlan()
	table.sort(plan, function(a, b)
		return a.at < b.at
	end)
	for _, entry in ipairs(plan) do
		scheduleEvent(function()
			local ok, err = pcall(entry.fn)
			if not ok then
				log(string.format('step at %s: error %s', tostring(entry.at), tostring(err)))
			end
		end, math.floor(entry.at * 1000))
	end
end

local function onGameStart()
	if started then
		log('entered the world again')
		return
	end
	started = true
	loginAt = now()
	log('entered the world')
	runPlan()
end

local function pickCharacter(tries)
	local list = rootWidget:recursiveGetChildById('characters')
	if list and list:getChildCount() > 0 and list:isVisible() then
		for _, child in ipairs(list:getChildren()) do
			if child.characterName == cfg.character then
				list:focusChild(child)
				scheduleEvent(function()
					_G.CharacterList.doLogin()
				end, 2000)
				return
			end
		end
		log('FAIL character list: ' .. cfg.character .. ' not in it')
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

function LunarisHelperSuite.init()
	local text = g_resources.fileExists('/lunaris_helper_suite/creds.txt') and g_resources.readFileContents('/lunaris_helper_suite/creds.txt')
	if not text then
		return -- not a suite run
	end
	local lines = {}
	for line in text:gmatch('[^\r\n]+') do
		lines[#lines + 1] = line
	end
	cfg = { email = lines[1], password = lines[2], character = lines[3] }
	log('start')
	-- the first Helper's settings for the character (D33 format), and no Helper 2 settings yet: moved over at login
	local old = g_settings.getNode('lunaris_helpers') or {}
	old[cfg.character] = {
		heal = { enabled = false, action = 'exura ico', percent = 90 },
		mana = { enabled = true, action = '268', percent = 30 },
		haste = { enabled = false, action = 'utani hur' },
		ring = { enabled = false, itemId = 3052 },
	}
	g_settings.setNode('lunaris_helpers', old)
	local new = g_settings.getNode('lunaris_helper') or {}
	for key in pairs(new) do
		if key:sub(-#cfg.character - 1) == '/' .. cfg.character then
			new[key] = nil
		end
	end
	g_settings.setNode('lunaris_helper', new)
	g_settings.set('autoReconnect', false)
	g_settings.set('lunaris_helper_rules', true)
	g_settings.save()
	-- what the Helper does and what the server says
	local h = H()
	h.debugLog = true
	h.presenceTestMode(true)
	h.presenceTouch()
	originalWarning = g_logger.warning
	g_logger.warning = function(message, ...)
		if type(message) == 'string' and message:sub(1, 10) == '[helpers] ' then
			actions[#actions + 1] = { at = now(), text = message:sub(11) }
		end
		return originalWarning(message, ...)
	end
	connect(g_game, {
		onGameStart = onGameStart,
		onTextMessage = function(mode, message)
			if type(message) == 'string' then
				texts[#texts + 1] = { at = now(), text = message }
			end
		end,
	})
	scheduleEvent(function()
		rootWidget:recursiveGetChildById('accountNameTextEdit'):setText(cfg.email)
		rootWidget:recursiveGetChildById('accountPasswordTextEdit'):setText(cfg.password)
		_G.EnterGame.doLogin()
		pickCharacter(0)
	end, 9000)
end

function LunarisHelperSuite.terminate()
	if originalWarning then
		g_logger.warning = originalWarning
	end
end
