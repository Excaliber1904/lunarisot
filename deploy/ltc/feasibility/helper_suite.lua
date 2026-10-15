-- Lunaris Client Helper 2 suite, client side (test only, never shipped). Run by deploy/ltc/feasibility/helper-run.ps1
-- together with the server helper deploy/tests/p4_helper_suite.lua (same seconds, counted from entering the world).
-- It logs in as "Bot Tester 9" (credentials from a temporary creds.txt), drives the Helper through its API (set,
-- setSlot, setAwayLimits, presenceTouch, the pause key) and checks what it did from its own action lines
-- ("[helpers] ...", debugLog) and the server's messages. Real keyboard and mouse are ignored during the run
-- (presenceTestMode), so someone using the computer meanwhile does not change the away times.
LunarisHelperSuite = {}

local cfg, results = {}, {}
local loginAt, started = nil, false
local actions, texts, notices = {}, {}, {} -- notices: the Helper's own messages on the game screen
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

-- the Helper window's text, at every picture of it: a text wider than its box, running under another widget of its
-- line or past the window's edge (found by eye: the amulet note ran under its button); checked at the end
local layoutIssues, layoutPictures, layoutTexts = {}, {}, 0
local function textSpan(widget)
	local rect, size = widget:getRect(), widget:getTextSize()
	local width = (size and size.width > 0) and size.width or rect.width
	local align, offset = widget:getTextAlign(), widget:getTextOffset()
	local x = rect.x + offset.x
	if math.floor(align / AlignHorizontalCenter) % 2 == 1 then
		x = rect.x + math.floor((rect.width - width) / 2)
	elseif math.floor(align / AlignRight) % 2 == 1 then
		x = rect.x + rect.width - width
	end
	return x, width, rect
end
local function checkLayout(picture)
	local w = rootWidget:recursiveGetChildById('lunarisHelpersWindow')
	if not w or not w:isVisible() then
		return
	end
	layoutPictures[#layoutPictures + 1] = picture
	local frame = w:getRect()
	local edge = frame.x + frame.width - 10 -- (inside the window's frame)
	local function walk(parent)
		local children = parent:getChildren()
		for _, child in ipairs(children) do
			if child:isVisible() then
				local text = child:getText()
				if text ~= '' and child:getClassName() ~= 'UITextEdit' then
					layoutTexts = layoutTexts + 1
					local x, width, rect = textSpan(child)
					local label = string.format('%s "%s"', picture, text)
					if width > rect.width + 1 then
						layoutIssues[#layoutIssues + 1] = string.format('%s is wider than its box (%d > %d px)', label, width, rect.width)
					elseif x + width > edge then
						layoutIssues[#layoutIssues + 1] = string.format('%s runs past the window edge by %d px', label, x + width - edge)
					end
					for _, other in ipairs(children) do
						local o = other:getRect()
						if other ~= child and other:isVisible() and o.x > x and o.x < x + width and o.y < rect.y + rect.height and rect.y < o.y + o.height then
							layoutIssues[#layoutIssues + 1] = string.format('%s runs under %s', label, other:getId())
						end
					end
				end
				walk(child)
			end
		end
	end
	walk(w)
end

-- a picture of the game screen (helper_<name>.png in the client's settings folder; the runner collects them)
local function shot(name)
	pcall(g_app.doScreenshot, 'helper_' .. name .. '.png')
	if name:find('^window_') then
		local ok, err = pcall(checkLayout, name)
		if not ok then
			layoutIssues[#layoutIssues + 1] = name .. ': the check failed: ' .. tostring(err)
		end
	end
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
	-- (from when skinning went on: the server's kill at its T+49 can come a little before this clock's 49, its clock
	-- starting up to a few tenths earlier, and one knife at 48.99 was missed)
	local n = count(actions, 'skin 5969', 46.5)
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
-- the team-check alert (D48): the game's notification sound and the status box flashing until the player answers
check(172.5, 'team_check_alert', function()
	local alert = H().lastAlert
	local status = rootWidget:recursiveGetChildById('helperStatus')
	local shown = status and status:isVisible() and status:getText() or 'hidden'
	-- (this PC build has the sounds: the notification's file must have played)
	local ok = alert ~= nil and alert.kind == 'teamCheck' and alert.file ~= nil and shown == 'Team Check: say !here'
	return ok, string.format('alert %s, sound file %s%s; the status box "%s"', alert and alert.kind or 'none', alert and tostring(alert.file) or '-', alert and alert.why and (' (' .. alert.why .. ')') or '', shown)
end)
check(175, 'team_check_pauses_attacking', function()
	local stop, attack = count(actions, 'stop attacking', 169), count(actions, 'attack ', 171)
	return stop >= 1 and attack == 0 and attacking() == 'nobody' and count(texts, 'say !here', 168) >= 1, string.format('after the team check: stopped x%d, new attacks x%d, state %s', stop, attack, H().get().state)
end)
at(176, function()
	H().presenceTouch()
end)
check(178, 'team_check_alert_ends', function()
	local status = rootWidget:recursiveGetChildById('helperStatus')
	local shown = status and status:getText() or ''
	return shown:find('Team Check', 1, true) == nil, string.format('after a key at 176 the status box says "%s"', shown)
end)
check(181, 'team_check_back', function()
	return count(actions, 'attack ', 176) >= 1, string.format('after a key: attacks x%d (the Helper never says !here: %d)', count(actions, 'attack ', 176), count(actions, '!here', 0))
end)

-- on a shared square (on top of Bot Tester 1, a tough rat east): since the engine's i08 (P0-E2, 2026-10-05, as Tibia)
-- the heal works there and the attack spell is refused; after a refusal the Helper backs off instead of trying every
-- tick. (A targeted spell: the Helper never casts an area spell with another player in its area, and Bot Tester 1
-- stands on the character's own square.)
at(185, function()
	H().presenceTouch()
	offAll()
	H().setSlot('heal', 1, { on = true, kind = 'spell', value = 'exura ico', percent = 90 })
	H().set('target', { on = true })
	H().set('caster', { on = true, keepMana = 0, turn = true })
	H().setSlot('caster', 1, { on = true, kind = 'spell', value = 'exori ico', monsters = 1 })
end)
check(195, 'refusal_backoff', function()
	local heals, casts, refusals = count(actions, 'exura ico', 186, 195), count(actions, 'exori ico', 186, 195), count(texts, 'Sorry, not possible.', 186, 195)
	return heals >= 1 and refusals >= 1 and casts >= 1 and casts <= 5, string.format('on a shared square: exura ico x%d (heals work there, as Tibia), exori ico x%d in 9 s, "Sorry, not possible." x%d (every tick would be about 8)', heals, casts, refusals)
end)
-- only the refused spell's kind waits (P0-E2's finding, 2026-10-05): the server keeps the health below the slot's 90%
-- (50% again at 188, 191 and 194), so the heal goes at its own cooldown, about every 1.1 s, while each refused exori
-- ico waits 2 s. (When every spell waited after a refusal, the heals went with the exori, every 2 s.)
check(195, 'refusal_heals_keep_pace', function()
	local times = {}
	for _, entry in ipairs(actions) do
		if entry.at >= since(186) and entry.at < since(195) and entry.text == 'exura ico' then
			times[#times + 1] = entry.at
		end
	end
	local longest = 0
	for i = 2, #times do
		longest = math.max(longest, times[i] - times[i - 1])
	end
	local refusals = count(texts, 'Sorry, not possible.', 186, 195)
	return #times >= 7 and longest <= 1500 and refusals >= 2, string.format('exura ico x%d in 9 s, longest wait between two %.1f s (at most 1.5), "Sorry, not possible." x%d', #times, longest / 1000, refusals)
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

-- ------------------------------------------------------------------------------------------- the window key, item boxes
-- (owner 2026-10-02) The window key shown under the status box, and items dragged onto the Helper's boxes. The server
-- puts a bag with brown mushrooms, a ham, a ring of healing and strong health potions in the backpack at 229.5. Each
-- drag uses the real widgets as OTClient does it: the item in the bag's window starts it, the drop goes to the widgets
-- under the mouse from the top until one takes it, the item ends it.
local function windowOf(id)
	for _, container in pairs(g_game.getContainers()) do
		local item = container:getContainerItem()
		if item and item:getId() == id then
			return container
		end
	end
end

local function helperWindow()
	return rootWidget:recursiveGetChildById('lunarisHelpersWindow')
end

local function box(rowId)
	local w = helperWindow()
	local row = w and w:recursiveGetChildById(rowId)
	return row and row:getChildById('slot')
end

local function itemWidgetFor(id)
	for _, container in pairs(g_game.getContainers()) do
		if container.itemsPanel then
			for _, child in ipairs(container.itemsPanel:getChildren()) do
				local item = child.getItem and child:getItem()
				if item and item:getId() == id then
					return child
				end
			end
		end
	end
end

-- the equipment's ring slot (game_inventory: the slot panel "ring" holds the item widget "item"; "ring.ring" is the
-- empty slot's button)
local function wornRingWidget()
	local inventory = modules.game_inventory
	local ui = inventory and inventory.inventoryController and inventory.inventoryController.ui
	local panel = ui and (ui.onPanel:isVisible() and ui.onPanel or ui.offPanel)
	return panel and panel.ring and panel.ring.item
end

local function within(widget, parent)
	while widget do
		if widget == parent then
			return true
		end
		widget = widget:getParent()
	end
	return false
end

-- returns the widget that took the drop (nil and why when the drag could not be made)
local function dragOnto(source, target)
	if not source or not target then
		return nil, 'no ' .. (source and 'box' or 'item to drag')
	end
	local rect = target:getRect()
	local pos = { x = rect.x + math.floor(rect.width / 2), y = rect.y + math.floor(rect.height / 2) }
	local under = rootWidget:recursiveGetChildrenByPos(pos)
	-- (only when the Helper's window is on top there: a drop on the map would throw the item)
	if not (under[1] and within(under[1], helperWindow())) then
		return nil, 'the box is not on top'
	end
	if not source:onDragEnter(pos) then
		return nil, 'the drag did not start'
	end
	local taker
	for _, child in ipairs(under) do
		local onDrop = child.onDrop
		if onDrop and onDrop(child, source, pos) then
			taker = child
			break
		end
	end
	source:onDragLeave(taker, pos)
	return taker
end

local function rightClick(widget)
	local rect = widget:getRect()
	signalcall(widget.onMouseRelease, widget, { x = rect.x + math.floor(rect.width / 2), y = rect.y + math.floor(rect.height / 2) }, MouseRightButton)
end

local function pressWindowKey()
	signalcall(rootWidget.onKeyDown, rootWidget, KeyJ, KeyboardCtrlModifier)
end

local function noticeSince(from)
	return notices[from + 1] and notices[from + 1].text or 'nothing'
end

at(229, function()
	H().presenceTouch()
	offAll()
	H().hide()
	H().set('gold', { on = true }) -- (something on: the status box and the hint under it show)
	H().set('food', { on = false, itemId = 0 }) -- (no food chosen: "Eat Any Food" starts disabled)
end)
at(230.5, function()
	local backpack = g_game.getLocalPlayer():getInventoryItem(InventorySlotBack)
	if backpack and not windowOf(backpack:getId()) then
		g_game.open(backpack, nil)
	end
end)
at(231.5, function()
	for _, container in pairs(g_game.getContainers()) do
		for _, item in ipairs(container:getItems()) do
			if item:getId() == 2853 then
				g_game.open(item, nil)
				return
			end
		end
	end
	log('item boxes: the bag was not found in an open container')
end)
check(233, 'window_key', function()
	local hint = rootWidget:recursiveGetChildById('helperKeyHint')
	local hintText = hint and hint:isVisible() and hint:getText() or 'none'
	pressWindowKey()
	local w = helperWindow()
	local opened = w ~= nil and w:isVisible()
	pressWindowKey()
	local closed = not (w and w:isVisible())
	return hintText == 'Open Helper: Ctrl+J' and opened and closed, string.format('under the status box: "%s"; Ctrl+J opened the window %s, closed it again %s', hintText, tostring(opened), tostring(closed))
end)
local anyFoodBefore = 'not seen'
at(233.5, function()
	shot('status_hint')
	H().show('Supplies')
	local button = helperWindow() and helperWindow():recursiveGetChildById('anyFood')
	anyFoodBefore = button and string.format('enabled %s, opacity %.2f', tostring(button:isEnabled()), button:getOpacity()) or 'no button'
end)
check(234.5, 'drop_food', function()
	local source = itemWidgetFor(3725)
	local before = source and source:getItem():getCount() or 0
	local taker, why = dragOnto(source, box('foodRow'))
	local after = itemWidgetFor(3725)
	local stays = after ~= nil and after == source and after:getItem():getCount() == before
	local s = H().get()
	return taker ~= nil and within(taker, helperWindow()) and s.food.itemId == 3725 and stays, string.format('food box: %d (taken by %s%s); the %d mushrooms stay in the bag: %s', s.food.itemId, taker and taker:getId() or 'nothing', why and (', ' .. why) or '', before, tostring(stays))
end)
-- "Eat Any Food" (the way back once a food is chosen) is enabled and looks it: its disabled look's opacity stayed when
-- the style itself set none
check(235, 'any_food_button', function()
	local w = helperWindow()
	local button = w and w:recursiveGetChildById('anyFood')
	local enabled, opacity = button and button:isEnabled(), button and button:getOpacity() or 0
	local wasOff = anyFoodBefore:find('enabled false', 1, true) ~= nil
	return wasOff and enabled and opacity == 1, string.format('no food chosen: %s; with a food chosen: enabled %s, opacity %.2f', anyFoodBefore, tostring(enabled), opacity)
end)
check(235.5, 'drop_ring', function()
	local taker, why = dragOnto(itemWidgetFor(3098), box('ringRow'))
	local s = H().get()
	return taker ~= nil and s.ring.itemId == 3098 and itemWidgetFor(3098) ~= nil, string.format('ring box: %d%s; the ring stays in the bag: %s', s.ring.itemId, why and (' (' .. why .. ')') or '', tostring(itemWidgetFor(3098) ~= nil))
end)
check(236.5, 'drop_refused', function()
	local from = #notices
	local taker = dragOnto(itemWidgetFor(3725), box('ringRow'))
	local s = H().get()
	local said = noticeSince(from)
	return taker ~= nil and s.ring.itemId == 3098 and said == 'This box takes a ring.', string.format('a mushroom on the ring box: ring box %d; the Helper said "%s"', s.ring.itemId, said)
end)
check(237.5, 'drop_outside', function()
	local w = helperWindow()
	local from = #notices
	local taker, why = dragOnto(itemWidgetFor(3725), w and w:getChildById('windowTitle'))
	local s = H().get()
	local said = noticeSince(from)
	return taker == w and s.food.itemId == 3725 and s.ring.itemId == 3098 and said:find('Drop it on a box', 1, true) ~= nil, string.format('a mushroom on the window title: taken by %s%s; the Helper said "%s"', taker and taker:getId() or 'nothing', why and (', ' .. why) or '', said)
end)
at(238, function()
	shot('window_supplies_chosen')
	H().show('Healing')
end)
check(238.5, 'drop_potion', function()
	local taker, why = dragOnto(itemWidgetFor(236), box('healRow3'))
	local slot = H().get().heal[3]
	return slot.kind == 'item' and slot.value == 236 and itemWidgetFor(236) ~= nil, string.format('heal slot 3: %s %s%s; the potions stay in the bag: %s', slot.kind, tostring(slot.value), why and (' (' .. why .. ')') or '', tostring(itemWidgetFor(236) ~= nil))
end)
-- the chosen food is eaten (not the ham, first in the server's list) and the chosen ring put on
at(240.5, function()
	H().hide()
	H().setSlot('heal', 3, { on = false })
	H().set('food', { on = true })
	H().set('ring', { on = true })
end)
check(247.5, 'chosen_food_and_ring', function()
	local mushroom, ham, ring = count(actions, 'eat 3725', 240.5), count(actions, 'eat 3582', 240.5), count(actions, 'ring 3098', 240.5)
	return mushroom == 1 and ham == 0 and ring >= 1, string.format('ate the chosen mushroom x%d (the ham, first in the list: x%d); put on the ring of healing x%d', mushroom, ham, ring)
end)
-- a right-click clears the ring box; the worn ring dragged from the equipment becomes the one carried (3100 -> 3098)
at(248.5, function()
	H().set('ring', { on = false })
	H().show('Supplies')
end)
check(249.5, 'right_click_and_worn_ring', function()
	local ringBox = box('ringRow')
	rightClick(ringBox)
	local cleared = H().get().ring.itemId
	local worn = wornRingWidget()
	local wornId = worn and worn:getItem() and worn:getItem():getId() or 0
	local _, why = dragOnto(worn, ringBox)
	local s = H().get()
	local still = worn and worn:getItem() and worn:getItem():getId() or 0
	return cleared == 0 and wornId == 3100 and s.ring.itemId == 3098 and still == 3100, string.format('right-click cleared the ring box: %d; the worn ring %d dragged onto it: %d%s; still worn: %d', cleared, wornId, s.ring.itemId, why and (' (' .. why .. ')') or '', still)
end)
check(250.5, 'wear_button', function()
	H().set('ring', { itemId = 0 })
	local button = helperWindow():recursiveGetChildById('wearRing')
	signalcall(button.onClick, button)
	local id = H().get().ring.itemId
	return id == 3098, string.format('"Use the Ring I Wear" with the worn ring (3100): %d', id)
end)
check(251.5, 'food_back_to_any', function()
	local foodBox = box('foodRow')
	rightClick(foodBox)
	local afterClick = H().get().food.itemId
	dragOnto(itemWidgetFor(3725), foodBox)
	local again = H().get().food.itemId
	local button = helperWindow():recursiveGetChildById('anyFood')
	local enabled = button:isEnabled()
	signalcall(button.onClick, button)
	local afterButton = H().get().food.itemId
	return afterClick == 0 and again == 3725 and enabled and afterButton == 0 and not button:isEnabled(), string.format('right-click: %d; dragged again: %d; "Eat Any Food" (enabled %s): %d', afterClick, again, tostring(enabled), afterButton)
end)
at(252.5, function()
	H().hide()
	offAll()
end)

-- ------------------------------------------------------------------------------------------- cures, amulet, training, shield
-- (D48 round 2, and the owner: "make sure it works with all items for its respective functions such as mana and
-- health potions, spirit potions, runes"). The server puts a bag in the backpack at 254.5: two ultimate healing runes,
-- two cure poison runes, three great spirit potions, a great fireball rune and a stone skin amulet. Every item goes to
-- its box by dragging.
at(254, function()
	H().presenceTouch()
	offAll()
end)
at(255.5, function()
	local backpack = g_game.getLocalPlayer():getInventoryItem(InventorySlotBack)
	if backpack and not windowOf(backpack:getId()) then
		g_game.open(backpack, nil)
	end
end)
at(256.5, function()
	for _, container in pairs(g_game.getContainers()) do
		for _, item in ipairs(container:getItems()) do
			if item:getId() == 2853 then
				g_game.open(item, nil)
				return
			end
		end
	end
	log('items: the bag was not found in an open container')
end)
-- a healing rune in a heal box, an attack rune in the Caster, the antidote rune on the poison cure; a great spirit
-- potion is refused while the character is a knight (paladins and monks only)
check(257.5, 'drop_each_kind', function()
	local done = {}
	H().show('Healing')
	dragOnto(itemWidgetFor(3160), box('healRow1'))
	local from = #notices
	dragOnto(itemWidgetFor(7642), box('healRow2'))
	local spiritRefused = noticeSince(from)
	from = #notices
	dragOnto(itemWidgetFor(7642), box('manaRow1'))
	local spiritManaRefused = noticeSince(from)
	H().show('Caster')
	local _, casterWhy = dragOnto(itemWidgetFor(3191), box('casterRow1'))
	H().show('Cures')
	dragOnto(itemWidgetFor(3153), box('poisonCureRow'))
	H().hide()
	local s = H().get()
	done[#done + 1] = string.format('heal 1: %s %s', s.heal[1].kind, tostring(s.heal[1].value))
	done[#done + 1] = string.format('heal 2: %s (spirit potion as a knight: "%s")', s.heal[2].kind, spiritRefused)
	done[#done + 1] = string.format('mana 1: %d ("%s")', s.mana[1].value, spiritManaRefused)
	done[#done + 1] = string.format('caster 1: %s %s%s', s.caster.slots[1].kind, tostring(s.caster.slots[1].value), casterWhy and (' (' .. casterWhy .. ')') or '')
	done[#done + 1] = string.format('poison cure: %s %s', s.cures.poison.kind, tostring(s.cures.poison.value))
	local ok = s.heal[1].kind == 'item' and s.heal[1].value == 3160 and s.heal[2].kind == 'none' and s.mana[1].value == 0
		and spiritRefused == 'Your vocation cannot use this potion.' and spiritManaRefused == spiritRefused
		and s.caster.slots[1].kind == 'item' and s.caster.slots[1].value == 3191 and s.cures.poison.kind == 'item' and s.cures.poison.value == 3153
	return ok, table.concat(done, '; ')
end)
at(258, function()
	H().setSlot('heal', 1, { on = true, percent = 50 })
	H().setSlot('caster', 1, { on = false })
	H().set('cures', { poison = { on = true, kind = 'item', value = 3153 }, paralysis = { on = true, kind = 'spell', value = 'exura ico' } })
	H().show('Cures')
end)
-- pictures of the new tabs, drawn by the client itself (nothing else on the screen gets in)
at(258.4, function()
	shot('window_cures')
	H().show('Supplies')
end)
at(258.8, function()
	shot('window_supplies')
	H().show('Training')
end)
at(259.2, function()
	shot('window_training')
	H().hide()
end)
check(263, 'heal_rune', function()
	local uses = count(actions, '3160', 258)
	return uses >= 1, string.format('health 40%% at 259: ultimate healing rune x%d', uses)
end)
check(269, 'cure_poison_rune', function()
	local uses = count(actions, '3153', 264)
	return uses >= 1, string.format('poisoned at 264: antidote rune x%d', uses)
end)
check(275, 'cure_paralysis', function()
	-- (from a second early, as the skin check: the server paralyses at its T+270; no exura ico since the poison at 264)
	local casts = count(actions, 'exura ico', 269)
	return casts >= 1, string.format('paralysed at 270 at full health: exura ico x%d', casts)
end)
-- an amulet dragged onto its box and put back on
check(276, 'drop_amulet', function()
	H().setSlot('heal', 1, { on = false })
	H().set('cures', { poison = { on = false }, paralysis = { on = false } })
	H().show('Supplies')
	local taker, why = dragOnto(itemWidgetFor(3081), box('amuletRow'))
	local id = H().get().amulet.itemId
	H().set('amulet', { on = true })
	H().hide()
	return id == 3081 and taker ~= nil, string.format('amulet box: %d%s', id, why and (' (' .. why .. ')') or '')
end)
check(281, 'amulet_put_on', function()
	local equips = count(actions, 'amulet 3081', 276)
	return equips >= 1, string.format('put on the stone skin amulet x%d', equips)
end)
-- mana training: utevo lux while mana is above 50%; nothing while it is below 95%
at(282, function()
	H().set('amulet', { on = false })
	H().set('manaTraining', { on = true, words = 'utevo lux', percent = 50 })
end)
check(288, 'mana_training', function()
	local casts = count(actions, 'utevo lux', 282)
	H().set('manaTraining', { percent = 95 })
	return casts >= 2, string.format('mana full, out of fights: utevo lux x%d in 6 s', casts)
end)
check(294, 'mana_training_waits', function()
	local casts = count(actions, 'utevo lux', 289.5)
	H().set('manaTraining', { on = false })
	return casts == 0, string.format('mana at half, the line at 95%%: utevo lux x%d', casts)
end)
-- spirit potions as a paladin (the server makes the character a royal paladin at 295): dragged into a heal box and a
-- mana box, then drunk for health and for mana
check(296.5, 'drop_spirit_as_paladin', function()
	H().show('Healing')
	dragOnto(itemWidgetFor(7642), box('healRow2'))
	dragOnto(itemWidgetFor(7642), box('manaRow1'))
	H().hide()
	local s = H().get()
	H().setSlot('heal', 2, { on = true, percent = 60 })
	H().setSlot('mana', 1, { on = true, percent = 30 })
	return s.heal[2].kind == 'item' and s.heal[2].value == 7642 and s.mana[1].value == 7642, string.format('as a royal paladin: heal 2 %s %s, mana 1 %d', s.heal[2].kind, tostring(s.heal[2].value), s.mana[1].value)
end)
check(306, 'spirit_potions', function()
	local drinks = count(actions, '7642', 296.5)
	H().setSlot('heal', 2, { on = false })
	H().setSlot('mana', 1, { on = false })
	return drinks >= 2, string.format('health 50%% at 298, mana 10%% at 302.5: great spirit potion x%d', drinks)
end)
-- magic shield (the server makes the character a master sorcerer at 306.5, outside a protection zone)
at(308, function()
	H().set('shield', { on = true, words = 'utamo vita' })
end)
check(313, 'magic_shield', function()
	local casts = count(actions, 'utamo vita', 308)
	local p = g_game.getLocalPlayer()
	-- (the client's shield icon is what keeps the Helper from casting it again once its cooldown is over)
	local shown = p:hasState(PlayerStates.ManaShield) or p:hasState(PlayerStates.NewManaShield)
	H().set('shield', { on = false })
	return casts == 1 and shown, string.format('as a master sorcerer outside a protection zone: utamo vita x%d; the client shows the shield: %s', casts, tostring(shown))
end)

-- ------------------------------------------------------------------------------------------- setups (D48 round 3)
-- presets, the suggested setup, a copy from another character's Helper (the suite puts one on this computer) and a
-- setup shared as text, there and back (without the clipboard, which belongs to whoever uses this computer)
local function copySourceKey()
	return g_game.getWorldName() .. '/Helper Copy Source'
end

local function confirmOk()
	local dialog = rootWidget:recursiveGetChildById('helperConfirm')
	local ok = dialog and dialog:getChildById('ok')
	if ok then
		signalcall(ok.onClick, ok)
	end
	return ok ~= nil
end

local function click(id)
	local w = helperWindow()
	local button = w and w:recursiveGetChildById(id)
	if button then
		signalcall(button.onClick, button)
	end
	return button ~= nil
end

at(315.5, function()
	offAll()
	-- another character's Helper on this computer: a sorcerer's exura vita in heal slot 1, exura ico in slot 2, strong haste
	local all = g_settings.getNode('lunaris_helper') or {}
	all[copySourceKey()] = { version = 2, heal = { { on = true, kind = 'spell', value = 'exura vita', percent = 40 }, { on = true, kind = 'spell', value = 'exura ico', percent = 70 } }, haste = { on = true, words = 'utani gran hur' } }
	g_settings.setNode('lunaris_helper', all)
	H().show('Setups')
end)
local presetSaved
at(316.3, function()
	H().setSlot('heal', 4, { on = false, kind = 'spell', value = 'exura', percent = 45 })
	helperWindow():recursiveGetChildById('presetName'):setText('Suite Hunt')
	click('presetSave')
	presetSaved = table.contains(H().presetNames(), 'Suite Hunt')
end)
at(316.7, function()
	shot('window_setups')
end)
check(317.1, 'presets', function()
	local w = helperWindow()
	local saved = presetSaved
	H().setSlot('heal', 4, { kind = 'none', value = 0 })
	local chip = w:recursiveGetChildById('preset:Suite Hunt')
	if chip then
		signalcall(chip.onClick, chip)
	end
	local back = H().get().heal[4]
	local restored = back.kind == 'spell' and back.value == 'exura' and back.percent == 45
	w:recursiveGetChildById('presetName'):setText('Suite Hunt')
	click('presetDelete')
	local gone = not table.contains(H().presetNames(), 'Suite Hunt')
	return saved and chip ~= nil and restored and gone, string.format('saved %s; its button %s; switched back to it: heal 4 %s %s %s%%; deleted %s', tostring(saved), chip and 'shown' or 'missing', back.kind, tostring(back.value), tostring(back.percent), tostring(gone))
end)
check(318, 'suggested_setup', function()
	click('suggest')
	local asked = confirmOk()
	local s = H().get()
	local slots = {}
	for i = 1, 3 do
		slots[i] = string.format('%s %s %d%%%s', s.heal[i].kind, tostring(s.heal[i].value), s.heal[i].percent, s.heal[i].on and '' or ' (off)')
	end
	-- a level 100 Elite Knight: exura gran ico for emergencies, the best health potion it carries, exura ico; a mana
	-- potion; paralysis by its cheapest healing spell, poison by exana pox
	local ok = asked and s.heal[1].kind == 'spell' and s.heal[1].value == 'exura gran ico' and s.heal[1].on and s.heal[2].kind == 'item' and s.heal[3].value == 'exura ico'
		and s.mana[1].value > 0 and s.cures.paralysis.kind == 'spell' and s.cures.poison.value == 'exana pox'
	return ok, string.format('asked first %s; heal %s; mana %d; paralysis %s, poison %s', tostring(asked), table.concat(slots, ' | '), s.mana[1].value, tostring(s.cures.paralysis.value), tostring(s.cures.poison.value))
end)
check(320, 'copy_from_character', function()
	local combo = helperWindow():recursiveGetChildById('copySource')
	combo:setCurrentOptionByData(copySourceKey(), true)
	local from = #notices
	click('copyButton')
	local asked = confirmOk()
	local s = H().get()
	local said = noticeSince(from)
	-- exura vita (sorcerers and druids) and utani gran hur (not for knights) are left out; exura ico is kept
	local ok = asked and s.heal[1].kind == 'none' and s.heal[2].kind == 'spell' and s.heal[2].value == 'exura ico' and s.haste.words == 'none' and said:find('2 line', 1, true) ~= nil
	return ok, string.format('heal 1 %s, heal 2 %s %s, haste %s; the Helper said "%s"', s.heal[1].kind, s.heal[2].kind, tostring(s.heal[2].value), s.haste.words, said)
end)
check(322, 'share_as_text', function()
	H().setSlot('heal', 5, { on = true, kind = 'spell', value = 'exura ico', percent = 65 })
	H().set('target', { on = false, order = 'health', ignore = { 'rat', 'cave rat' } })
	local text = H().shareText()
	offAll()
	H().set('target', { order = 'nearest', ignore = {} })
	local pasted = H().pasteSetup(text) and confirmOk()
	local after = H().get()
	local same = after.heal[5].value == 'exura ico' and after.heal[5].percent == 65 and after.target.order == 'health' and #after.target.ignore == 2
	local from = #notices
	local refused = not H().pasteSetup('LH1-not a setup')
	local said = noticeSince(from)
	return text:sub(1, 4) == 'LH1-' and #text < 2000 and pasted and same and refused and said == 'That setup text is broken: copy it again.', string.format('%d letters (starts %s); pasted back: heal 5 %s %s%%, order %s, ignore %d; a broken text: "%s"', #text, text:sub(1, 4), tostring(after.heal[5].value), tostring(after.heal[5].percent), after.target.order, #after.target.ignore, said)
end)
at(323, function()
	H().hide()
	offAll()
	H().set('target', { order = 'nearest', ignore = {} })
	local all = g_settings.getNode('lunaris_helper') or {}
	all[copySourceKey()] = nil
	g_settings.setNode('lunaris_helper', all)
end)

-- ------------------------------------------------------------------------------------------- alerts and the attack key
-- (D48 round 4) The attack key (Alt+A) stops auto-target and the Caster and starts them again (a rat east of the
-- character from 325.5); Bot Tester 1 coming on screen rings the player alarm; potions below the number show under the
-- status box. (The team-check alert is checked with the team check at 169.)
local function pressAttackKey()
	signalcall(rootWidget.onKeyDown, rootWidget, KeyA, KeyboardAltModifier)
end

local function hintText(id)
	local hint = rootWidget:recursiveGetChildById(id)
	return hint and hint:isVisible() and hint:getText() or 'hidden'
end

at(324, function()
	H().presenceTouch()
	offAll()
	H().set('target', { on = true, order = 'nearest', ignore = {} })
	pressAttackKey()
end)
check(329, 'attack_key_off', function()
	local attacks = count(actions, 'attack ', 325.5)
	local s = H().get()
	local hint = hintText('helperAttackHint')
	return s.attackOff and attacks == 0 and hint == 'Attacking: Off (Alt+A)', string.format('Alt+A: attacking off %s; a rat east from 325.5: attacks x%d; under the status box "%s"', tostring(s.attackOff), attacks, hint)
end)
at(329.5, function()
	pressAttackKey()
end)
check(333, 'attack_key_on', function()
	local attacks = count(actions, 'attack ', 329.5)
	local hint = hintText('helperAttackHint')
	return not H().get().attackOff and attacks >= 1 and hint == 'Attacking: On (Alt+A)', string.format('Alt+A again: attacks x%d; under the status box "%s"', attacks, hint)
end)
at(333.5, function()
	H().set('target', { on = false })
	H().set('alerts', { playerAlarm = true })
end)
check(337, 'player_alarm', function()
	local alert = H().lastAlert
	local status = rootWidget:recursiveGetChildById('helperStatus')
	local shown = status and status:getText() or ''
	H().set('alerts', { playerAlarm = false })
	local ok = alert ~= nil and alert.kind == 'player' and alert.text == 'Bot Tester 1' and alert.at >= since(334) and alert.file ~= nil
	return ok, string.format('Bot Tester 1 came on screen at 335: alarm %s for %s, sound file %s%s; the status box "%s"', alert and alert.kind or 'none', alert and alert.text or '-', alert and tostring(alert.file) or '-', alert and alert.why and (' (' .. alert.why .. ')') or '', shown)
end)
at(338, function()
	-- health potions in heal slot 1 (on, below 5%: not drunk); the warning below 500 pieces
	H().setSlot('heal', 1, { on = true, kind = 'item', value = 266, percent = 5 })
	H().set('alerts', { lowSupply = true, lowCount = 500 })
end)
at(340.5, function()
	shot('status_alerts')
end)
check(341, 'low_supply_warning', function()
	local shown = hintText('helperSupplyHint')
	H().set('alerts', { lowCount = 5 })
	return shown:find('Low: Health Potion', 1, true) ~= nil, string.format('health potions in heal slot 1, the warning below 500: "%s"', shown)
end)
check(344, 'low_supply_clears', function()
	local shown = hintText('helperSupplyHint')
	H().setSlot('heal', 1, { on = false })
	H().set('alerts', { lowCount = 20 })
	H().show('Settings')
	return shown == 'hidden', string.format('the warning below 5 now: "%s"', shown)
end)
at(344.5, function()
	shot('window_settings')
	H().show('Targeting')
end)
at(344.8, function()
	shot('window_targeting')
	H().show('Supplies')
end)
-- the layout check itself finds a text under a button: the amulet note's first wording, put back for a moment
check(345, 'layout_check_finds', function()
	local w = helperWindow()
	local row = w and w:recursiveGetChildById('amuletRow')
	if not row then
		return false, 'no amulet row'
	end
	local before, pictures, texts, text = #layoutIssues, #layoutPictures, layoutTexts, row.note:getText()
	row.note:setText('Drag an amulet here, or wear it and press the button')
	checkLayout('selftest')
	row.note:setText(text)
	layoutTexts = texts
	local found = {}
	for i = #layoutIssues, before + 1, -1 do
		table.insert(found, 1, layoutIssues[i])
		layoutIssues[i] = nil
	end
	layoutPictures[pictures + 1] = nil -- (not a picture)
	H().hide()
	local hit = table.concat(found, '; ')
	return hit:find('runs under wearAmulet', 1, true) ~= nil, 'the first amulet note: ' .. (hit ~= '' and hit or 'nothing found')
end)
check(345.2, 'layout_text_fits', function()
	local shown = #layoutIssues > 0 and table.concat(layoutIssues, '; ') or 'every text fits'
	return #layoutPictures >= 9 and #layoutIssues == 0, string.format('%d window pictures, %d texts checked (%s): %s', #layoutPictures, layoutTexts, table.concat(layoutPictures, ', '), shown)
end)

-- ------------------------------------------------------------------------------------------- off the window (B2)
-- (the owner, 2026-10-14: "have the helper switch to nearest target again when a monster moves off screen"; playtest
-- chat B) The server half puts a tough rat 2 squares east and a tough cave rat 5 east at B; at B + 4 it takes the
-- attacked rat just off the game window (8 east: the client still knows it and Canary's attack holds) and keeps it
-- there. The Helper drops it and attacks the cave rat in the same think, and never the rat again; Escape still pauses it
-- 3 s. At B + 13 the attacked cave rat, hurt, goes off the window (6 south) and a tough rat comes 3 east: dropped, the
-- rat attacked at once. At B + 16 that rat leaves the server's view ("Target lost.") and a wolf stands 2 west: the wolf
-- at once, no pause.
local B = 346
-- the milliseconds from the first entry of `list` containing `fromText` (from second `sinceSecond`) to the Helper's next
-- action `toText`, or nil
local function gapTo(list, fromText, toText, sinceSecond)
	local t0
	for _, entry in ipairs(list) do
		if entry.at >= since(sinceSecond) and entry.text:find(fromText, 1, true) then
			t0 = entry.at
			break
		end
	end
	if not t0 then
		return nil
	end
	for _, entry in ipairs(actions) do
		if entry.at >= t0 and entry.text == toText then
			return entry.at - t0
		end
	end
	return nil
end
at(B, function()
	H().presenceTouch()
	offAll()
	H().set('target', { on = true, order = 'nearest', ignore = {} })
end)
check(B + 3.5, 'target_nearest', function()
	return attacking() == 'Rat', 'attacking ' .. attacking() .. ' (a rat 2 squares east, a cave rat 5 east)'
end)
check(B + 6.5, 'off_window_switch', function()
	local ms = gapTo(actions, 'target off screen', 'attack Cave Rat', B + 3.5)
	return ms ~= nil and ms <= 150 and attacking() == 'Cave Rat', string.format('the rat 8 squares east (off the window, still known): dropped, the cave rat attacked %s ms after (one think is 100); attacking %s', tostring(ms), attacking())
end)
check(B + 7.9, 'never_off_window', function()
	local again = count(actions, 'attack Rat', B + 4)
	return again == 0 and attacking() == 'Cave Rat', string.format('the rat off the window attacked again x%d; attacking %s', again, attacking())
end)
at(B + 8, function()
	H().presenceTouch()
	g_game.cancelAttackAndFollow() -- (what Escape does: game_interface)
end)
check(B + 10.5, 'escape_still_pauses', function()
	local n = count(actions, 'attack ', B + 8)
	return n == 0 and attacking() == 'nobody', string.format('after Escape: attacks x%d in 2.5 s (attacking %s)', n, attacking())
end)
check(B + 12.5, 'escape_pause_ends', function()
	local n = count(actions, 'attack Cave Rat', B + 10.9)
	return n >= 1 and attacking() == 'Cave Rat', string.format('3 s after Escape: the cave rat attacked again x%d (attacking %s)', n, attacking())
end)
check(B + 15.5, 'hurt_target_off_window', function()
	local ms = gapTo(actions, 'target off screen', 'attack Rat', B + 12.5)
	return ms ~= nil and ms <= 150 and attacking() == 'Rat', string.format('the hurt cave rat 6 squares south: dropped, the new rat attacked %s ms after; attacking %s', tostring(ms), attacking())
end)
check(B + 19, 'target_lost_no_pause', function()
	local ms = gapTo(texts, 'Target lost.', 'attack Wolf', B + 15.5)
	return ms ~= nil and ms <= 400 and attacking() == 'Wolf', string.format('"Target lost." (the rat out of the server\'s view): the wolf attacked %s ms after (the pause would be 3000); attacking %s', tostring(ms), attacking())
end)
at(B + 20, function()
	offAll()
end)

-- settings kept for the character and reconnect: every step counted from R (the server kicks at R + 4 and, after 12 s
-- away, at R + 29)
local R = 370
at(R, function()
	H().presenceTouch()
	offAll()
	H().setSlot('heal', 6, { on = false, kind = 'spell', value = 'exura', percent = 45 })
	g_settings.set('autoReconnect', true)
end)

-- containers the server opens again at login are the character's own: a bag with 100 gold (the server puts it in the
-- backpack at R + 0.5), open in a window of its own at the kick, then changed after the reconnect
at(R + 1, function()
	local backpack = g_game.getLocalPlayer():getInventoryItem(InventorySlotBack)
	if backpack and not windowOf(backpack:getId()) then
		g_game.open(backpack, nil)
	end
end)
at(R + 2, function()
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
-- (P0-E2, 2026-10-05: on a busy PC the reconnect took 5.1 s instead of 4.4, the character came back at R + 9.47 and the
-- Helper, which has no settings while logged out, dropped the "gold on": it is set again until the character is back)
at(R + 9, function()
	local function goldOn(tries)
		if g_game.isOnline() and H().set('gold', { on = true }) then
			return
		end
		if tries > 0 then
			scheduleEvent(function()
				goldOn(tries - 1)
			end, 250)
		end
	end
	goldOn(12)
end)
check(R + 13, 'login_containers', function()
	local up, bag = count(actions, 'change 3031', R + 9), windowOf(2853)
	H().set('gold', { on = false })
	local ok = up == 1 and bag ~= nil
	return ok, string.format('the bag opened again by the server at login: %s; its 100 gold changed x%d%s', bag and 'open' or 'not open', up, ok and '' or ('; server: ' .. textsBetween(R + 9, R + 13)))
end)

check(R + 15, 'reconnect_and_settings_kept', function()
	local s = g_game.isOnline() and H().get()
	local slot = s and s.heal[6]
	return s and slot.kind == 'spell' and slot.value == 'exura' and slot.percent == 45, string.format('online again %s; heal slot 6 %s %s %s%%', tostring(g_game.isOnline()), slot and slot.kind or '-', slot and tostring(slot.value) or '-', slot and tostring(slot.percent) or '-')
end)
at(R + 15.5, function()
	H().setAwayLimits(10, 12)
end)
check(R + 41, 'no_reconnect_when_away', function()
	return not g_game.isOnline(), 'online ' .. tostring(g_game.isOnline()) .. ' after the second kick (away 12 s and more)'
end)
at(R + 42, function()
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

-- ------------------------------------------------------------------------------------------- spell names (B1)
-- (the owner, 2026-10-14: "include the name of the spell in the ingame helper"; playtest chat B) Before the login, on the
-- Helper's preview window, with each vocation's own lists: every spell in a list reads "Name (words)"; a box holding a
-- spell draws "Name (words)" when it fits and the name alone only when it does not, inside the box beside its arrow,
-- and names the spell in its tooltip; the spell's picture shows its icon and names it in its tooltip (name, words, mana,
-- level, then the box's own hint), and the mouse reaches it there; the list opened under a box has room for its longest
-- line and stays on the screen, at 1280 x 800 and at 1020 x 644. Every spell a box offers is chosen in turn (the
-- window's own code draws it), and every tab is pictured for the layout check at both sizes.
local NAME_VOCATIONS = { 11, 12, 13, 14, 15 } -- Elite Knight, Royal Paladin, Master Sorcerer, Elder Druid, Exalted Monk
local NAME_SIZES = { { 'size_1280', 1280, 800 }, { 'size_1020', 1020, 644 } }
-- (OTClient's own spell list lacks the two lesser spells: TibiaWiki's icons are these pictures of spell-icons-32x32)
local NAME_ICONS = { ['exori infir con'] = 159, ['exori infir min'] = 160 }
local HINT_HEAL, HINT_CASTER = 'Drag a health potion or a healing rune here.', 'Drag an attack rune here.'
local function cureBox(key, hint)
	return { tab = 'Cures', row = key .. 'CureRow', hint = hint, set = function(s, words)
		s.cures[key] = { on = false, kind = 'spell', value = words }
	end }
end
local NAME_BOXES = {
	{ tab = 'Healing', row = 'healRow1', hint = HINT_HEAL, set = function(s, words)
		s.heal[1] = { on = false, kind = 'spell', value = words, percent = 50 }
	end },
	{ tab = 'Caster', row = 'casterRow1', hint = HINT_CASTER, set = function(s, words)
		s.caster.slots[1] = { on = false, kind = 'spell', value = words, monsters = 1 }
	end },
	cureBox('paralysis', 'Drag a healing rune here, or choose a spell.'),
	cureBox('poison', 'Drag a cure poison rune here, or choose a spell.'),
	cureBox('fire', 'Choose the spell in the list.'),
	cureBox('energy', 'Choose the spell in the list.'),
	cureBox('bleeding', 'Choose the spell in the list.'),
	cureBox('curse', 'Choose the spell in the list.'),
	{ tab = 'Supplies', row = 'hasteRow', set = function(s, words)
		s.haste.words = words
	end },
	{ tab = 'Supplies', row = 'shieldRow', set = function(s, words)
		s.shield.words = words
	end },
	{ tab = 'Training', row = 'manaTrainingRow', set = function(s, words)
		s.manaTraining.words = words
	end },
}
local NAME_TABS = { 'Healing', 'Cures', 'Supplies', 'Training', 'Caster' }

-- a row's choice box (the slot rows' "action", the tool rows' box on the right) and its picture
local function rowParts(rowId)
	local w = helperWindow()
	local row = w and w:recursiveGetChildById(rowId)
	if not row or not row:isVisible() then
		return nil
	end
	local combo
	for _, child in ipairs(row:getChildren()) do
		if child:getClassName() == 'UIComboBox' then
			combo = child
		end
	end
	return row, combo, row:getChildById('slot')
end

local function spellOf(words)
	return H().HelperData.spells[words]
end

local function expectedTip(words)
	local spell = spellOf(words)
	return string.format('%s\nWords: %s\nMana: %d\nLevel: %d', spell.name, words, spell.mana or 0, spell.level or 0)
end

local function textWidth(widget, text)
	local before = widget:getText()
	widget:setText(text)
	local width = widget:getTextSize().width
	widget:setText(before)
	return width
end

-- the spells a box offers (its own options), each "spell:<words>"
local function offeredSpells(combo)
	local list = {}
	for _, option in ipairs(combo.options or {}) do
		local words = tostring(option.data or ''):match('^spell:(.+)$')
		if words then
			list[#list + 1] = { words = words, text = option.text }
		end
	end
	return list
end

-- one box holding one spell, as the window drew it: problems added to `bad`
local function checkChosenSpell(box, words, combo, slot, bad, label)
	local spell = spellOf(words)
	local full = spell.name .. ' (' .. words .. ')'
	local drawn = combo:getText()
	local offset = combo:getTextOffset().x
	if drawn == spell.name and drawn ~= full then
		box.short = (box.short or 0) + 1
	end
	if drawn ~= full and drawn ~= spell.name then
		bad[#bad + 1] = string.format('%s: the box draws "%s"', label, drawn)
	elseif combo:getTextSize().width > combo:getWidth() - offset - 22 then
		bad[#bad + 1] = string.format('%s: "%s" runs under the arrow (%d px in %d)', label, drawn, combo:getTextSize().width, combo:getWidth() - offset - 22)
	elseif drawn == spell.name and textWidth(combo, full) <= combo:getWidth() - offset - 26 then
		bad[#bad + 1] = string.format('%s: the name alone though "%s" fits', label, full)
	end
	if combo:getTooltip() ~= expectedTip(words) then
		bad[#bad + 1] = string.format('%s: the box\'s tooltip is "%s"', label, tostring(combo:getTooltip()))
	end
	local picture = slot:getChildById('spell')
	local info = Spells.getSpellByWords(words)
	local icon = info and type(info.clientId) == 'number' and info.clientId or NAME_ICONS[words]
	local clip = picture:getImageClip()
	if not icon or not picture:isVisible() or clip.x ~= icon * 32 then
		bad[#bad + 1] = string.format('%s: the picture %s (clip x %d, icon %s)', label, picture:isVisible() and 'shown' or 'missing', clip.x, tostring(icon))
	end
	local tip = expectedTip(words) .. (box.hint and ('\n\n' .. box.hint) or '')
	if slot:getTooltip() ~= tip then
		bad[#bad + 1] = string.format('%s: the picture\'s tooltip is "%s"', label, tostring(slot:getTooltip()))
	end
	-- (the row list is laid out a frame after rows show or hide, as when the vocation changed: laid out now)
	local list = slot:getParent():getParent()
	local layout = list and list:getLayout()
	if layout then
		layout:update()
	end
	local rect = slot:getRect()
	local hit
	for _, widget in ipairs(rootWidget:recursiveGetChildrenByPos({ x = rect.x + math.floor(rect.width / 2), y = rect.y + math.floor(rect.height / 2) })) do
		if not widget:isPhantom() then
			hit = widget
			break
		end
	end
	if hit ~= slot then
		bad[#bad + 1] = string.format('%s: the mouse over the picture reaches %s', label, hit and hit:getId() or 'nothing')
	end
end

-- the list a box opens: a line wider than the room the list gives it, or a list off the screen
local function checkMenu(combo, bad, label)
	local before = {}
	for _, child in ipairs(rootWidget:getChildren()) do
		before[child] = true
	end
	combo:onMousePress(combo:getPosition(), MouseLeftButton)
	local menu
	for _, child in ipairs(rootWidget:getChildren()) do
		if not before[child] then
			menu = child
		end
	end
	if not menu then
		bad[#bad + 1] = label .. ': no list opened'
		return 0
	end
	local room = menu:getWidth() - menu:getPaddingLeft() - menu:getPaddingRight() - (menu.scrollBar and menu.scrollBar:getWidth() or 0)
	local lines = 0
	for _, line in ipairs((menu.scrollArea or menu):getChildren()) do
		if line:getText() ~= '' then
			lines = lines + 1
			if line:getTextSize().width + line:getTextOffset().x > room then
				bad[#bad + 1] = string.format('%s: "%s" is cut (%d px in %d)', label, line:getText(), line:getTextSize().width + line:getTextOffset().x, room)
			end
		end
	end
	local r, root = menu:getRect(), rootWidget:getRect()
	if r.x < root.x or r.y < root.y or r.x + r.width > root.x + root.width or r.y + r.height > root.y + root.height then
		bad[#bad + 1] = string.format('%s: the list (%d,%d %dx%d) leaves the screen', label, r.x, r.y, r.width, r.height)
	end
	menu:destroy()
	return lines
end

-- the air between a row's choice box and the texts beside it (its notes, "Below", "At Target"): at least 10 px; the
-- smallest is kept for the result
local function checkGap(row, combo, counts, bad, label)
	local c = combo:getRect()
	for _, child in ipairs(row:getChildren()) do
		if child ~= combo and child:isVisible() and child:getClassName() == 'UILabel' and child:getText() ~= '' then
			local x, width, rect = textSpan(child)
			if rect.y < c.y + c.height and c.y < rect.y + rect.height then
				local gap = x + width <= c.x and c.x - (x + width) or x - (c.x + c.width)
				if not counts.gap or gap < counts.gap then
					counts.gap, counts.gapAt = gap, label .. ' "' .. child:getText() .. '"'
				end
				if gap < 10 then
					bad[#bad + 1] = string.format('%s: "%s" is %d px from the box', label, child:getText(), gap)
				end
			end
		end
	end
end

-- each vocation's lists and every spell chosen in every box (one pass, at the current size)
local function checkNames(size, counts, bad)
	local h = H()
	for _, vocation in ipairs(NAME_VOCATIONS) do
		h.previewVocation = vocation
		for _, box in ipairs(NAME_BOXES) do
			h.show(box.tab)
			local row, combo, slot = rowParts(box.row)
			if row and combo then
				local label = string.format('%s %d %s', size, vocation, box.row)
				for _, offer in ipairs(offeredSpells(combo)) do
					counts.options = counts.options + 1
					local spell = spellOf(offer.words)
					if not spell or offer.text ~= spell.name .. ' (' .. offer.words .. ')' then
						bad[#bad + 1] = string.format('%s: the list reads "%s"', label, offer.text)
					end
				end
				counts.lines = counts.lines + checkMenu(combo, bad, label)
				counts.menus = counts.menus + 1
				for _, offer in ipairs(offeredSpells(combo)) do
					box.set(h.settings, offer.words)
					h.refreshWindow()
					row, combo, slot = rowParts(box.row)
					checkChosenSpell(box, offer.words, combo, slot, bad, label .. ' ' .. offer.words)
					checkGap(row, combo, counts, bad, label .. ' ' .. offer.words)
					counts.chosen = counts.chosen + 1
				end
			end
		end
	end
end

-- the whole phase, step by step (the window takes the size a moment after the resize); done() when it ended
local function namesPhase(done)
	local h = H()
	local counts, bad = { options = 0, chosen = 0, menus = 0, lines = 0 }, {}
	local issuesBefore = #layoutIssues
	local steps = {}
	local function step(ms, fn)
		steps[#steps + 1] = { ms = ms, fn = fn }
	end
	step(0, function()
		h.preview('Healing')
	end)
	for _, size in ipairs(NAME_SIZES) do
		step(300, function()
			g_window.resize({ width = size[2], height = size[3] })
		end)
		step(900, function()
			local root = rootWidget:getSize()
			if root.width ~= size[2] or root.height ~= size[3] then
				bad[#bad + 1] = string.format('%s: the screen is %dx%d', size[1], root.width, root.height)
			end
			checkNames(size[1], counts, bad)
			h.previewVocation = 11
		end)
		for _, tab in ipairs(NAME_TABS) do
			step(150, function()
				h.show(tab)
			end)
			step(150, function()
				shot('window_names_' .. tab:lower() .. '_' .. size[1])
			end)
		end
	end
	step(150, function()
		h.hide()
		g_window.resize({ width = 1280, height = 800 })
		local shown = #bad > 0 and table.concat(bad, '; ', 1, math.min(#bad, 8)) or 'all as they should be'
		local short = {}
		for _, box in ipairs(NAME_BOXES) do
			if box.short then
				short[#short + 1] = box.row .. ' ' .. box.short
			end
			box.short = nil
		end
		result('spell_names', #bad == 0 and counts.chosen > 0 and counts.lines > 0 and counts.gap ~= nil, string.format('%d spells in the lists, %d chosen in their boxes (the name alone, the words not fitting: %s; the least air beside a box %s px, %s), %d lists opened (%d lines), %d problems: %s', counts.options, counts.chosen, #short > 0 and table.concat(short, ', ') or 'none', tostring(counts.gap), tostring(counts.gapAt), counts.menus, counts.lines, #bad, shown))
		local issues = {}
		for i = issuesBefore + 1, #layoutIssues do
			issues[#issues + 1] = layoutIssues[i]
		end
		result('spell_names_layout', #issues == 0, #issues == 0 and 'every text of the five tabs fits at 1280 x 800 and 1020 x 644' or table.concat(issues, '; '))
	end)
	local i = 0
	local function nextStep()
		i = i + 1
		local s = steps[i]
		if not s then
			return done()
		end
		scheduleEvent(function()
			local ok, err = pcall(s.fn)
			if not ok then
				result('spell_names_step', false, 'step ' .. i .. ': error ' .. tostring(err))
			end
			nextStep()
		end, s.ms)
	end
	nextStep()
end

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
	-- LunarisOT's character list (client_lunaris_screen): the character chosen as a click on its row would, then Enter
	local screen = _G.LunarisScreen
	if screen and screen.showing and screen.showing('chars') then
		if not screen.choose(cfg.character) then
			log('FAIL character list: ' .. cfg.character .. ' not in it')
			return
		end
		scheduleEvent(function()
			screen.find('chars', 'enterButton').onClick()
		end, 2000)
		return
	end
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

-- LunarisOT's login screen (client_lunaris_screen): once it shows, the e-mail and the password typed into its Sign In
-- card, then its Sign In button (a client without it: the old login window's fields)
local function signIn(tries)
	local screen = _G.LunarisScreen
	if screen and screen.showing then
		if not screen.showing('login') then
			if tries > 60 then
				log('FAIL login screen: never shown')
				return
			end
			scheduleEvent(function()
				signIn(tries + 1)
			end, 500)
			return
		end
		-- (the runner stops the client by force, which leaves a session mark: the next start asked "did not close
		-- normally: send a report?" over the sign-in and the windows this suite clicks. helper-run.ps1 clears the marks
		-- since client chat 3, 2026-10-07)
		local question = _G.LunarisReports and LunarisReports.question and LunarisReports.question()
		local asked = question ~= nil and not question:isDestroyed()
		result('start_no_report_question', not asked, asked and 'the report question shows at the start' or 'no report question at the start')
		screen.find('login', 'emailField'):setText(cfg.email)
		screen.find('login', 'passwordField'):setText(cfg.password)
		screen.find('login', 'loginButton').onClick()
	else
		rootWidget:recursiveGetChildById('accountNameTextEdit'):setText(cfg.email)
		rootWidget:recursiveGetChildById('accountPasswordTextEdit'):setText(cfg.password)
		_G.EnterGame.doLogin()
	end
	pickCharacter(0)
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
	-- (helper-run.ps1 -Offline writes "offline" alone: only the spell names before the login, no server)
	cfg = { email = lines[1], password = lines[2], character = lines[3], offline = lines[1] == 'offline' }
	log('start')
	-- the first Helper's settings for the character (D33 format), and no Helper 2 settings yet: moved over at login
	if not cfg.offline then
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
	end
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
	local textmessage = modules.game_textmessage
	if textmessage and textmessage.displayFailureMessage then
		local display = textmessage.displayFailureMessage
		textmessage.displayFailureMessage = function(message, ...)
			notices[#notices + 1] = { at = now(), text = tostring(message) }
			return display(message, ...)
		end
	end
	connect(g_game, {
		onGameStart = onGameStart,
		onTextMessage = function(mode, message)
			if type(message) == 'string' then
				texts[#texts + 1] = { at = now(), text = message }
			end
		end,
	})
	-- the spell names first, on the login screen (B1), then the sign-in, at 9 s at the earliest as before
	local startedAt = now()
	scheduleEvent(function()
		namesPhase(function()
			if cfg.offline then
				local failed = 0
				for _, r in ipairs(results) do
					failed = failed + (r.ok and 0 or 1)
				end
				log(string.format('DONE %d passed, %d failed', #results - failed, failed))
				return
			end
			scheduleEvent(function()
				signIn(0)
			end, math.max(0, 9000 - (now() - startedAt)))
		end)
	end, 1500)
end

function LunarisHelperSuite.terminate()
	if originalWarning then
		g_logger.warning = originalWarning
	end
end
