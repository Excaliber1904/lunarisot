-- The Helper's window (D47, the owner-approved design), the top-bar button, the status button on the game screen and
-- the pause key. Every change is saved at once. Choices come only from the server's lists (helper_data.lua), filtered
-- to the character's vocation.

local window, topButton, statusButton, rulesWindow
local rows = { heal = {}, mana = {}, caster = {} }
local tools = {}
local panels = {}
local refreshEvent
local filling = false
local capturingKey = false

local PAUSE_CATEGORY, PAUSE_ACTION, PAUSE_DEFAULT = "Helper", "Pause or Resume the Helper", "Alt+H"
local STATUS_SETTING, RULES_SETTING = "lunaris_helper_status", "lunaris_helper_rules"
local STATE_TEXT = { on = "Helper: On", paused = "Helper: Paused", arena = "Helper: Arena", away = "Helper: Away", asleep = "Helper: Away", off = "Helper: Off" }
local STATE_COLOR = { on = "#f2e2b4", paused = "#f5965a", arena = "#9aa3c0", away = "#9aa3c0", asleep = "#9aa3c0", off = "#9aa3c0" }
local STATE_ICON = { on = "/images/lunaris/helper_on", paused = "/images/lunaris/helper_paused" }
local NONE = "none"

-- ------------------------------------------------------------------------------------------- small helpers
local function player()
	return g_game.getLocalPlayer()
end

local function fitsVocation(list, vocation)
	return not list or #list == 0 or table.contains(list, vocation)
end

local function choiceKey(kind, value)
	return (kind == "spell" or kind == "item") and (kind .. ":" .. tostring(value)) or NONE
end

local function parseChoice(key)
	local kind, value = tostring(key or ""):match("^(%a+):(.+)$")
	if kind == "item" then
		return "item", tonumber(value)
	elseif kind == "spell" then
		return "spell", value
	end
	return NONE, 0
end

local function anyOn()
	if not settings then
		return false
	end
	for _, list in ipairs({ settings.heal, settings.mana, settings.caster.slots }) do
		for _, slot in ipairs(list) do
			if slot.on then
				return true
			end
		end
	end
	for _, key in ipairs({ "haste", "ring", "food", "gold", "skin", "stake", "training", "target" }) do
		if settings[key].on then
			return true
		end
	end
	return settings.caster.on
end

function pauseKeyText()
	local ok, keys = pcall(Keybind.getKeybindKeys, PAUSE_CATEGORY, PAUSE_ACTION)
	local key = ok and keys and keys.primary or ""
	return key ~= "" and key or PAUSE_DEFAULT
end

local function changed()
	saveSettings()
	refreshWindow()
end

-- a number with - and + (percent, monsters): value within min..max, moving by step
local function setupStepper(widget, min, max, step, suffix, get, put)
	local function show()
		widget:getChildById("value"):setText(tostring(get()) .. suffix)
	end
	widget:getChildById("minus").onClick = function()
		put(math.max(min, get() - step))
		show()
		changed()
	end
	widget:getChildById("plus").onClick = function()
		put(math.min(max, get() + step))
		show()
		changed()
	end
	widget.onMouseWheel = function(_, _, direction)
		if direction == MouseWheelUp then
			put(math.min(max, get() + step))
		else
			put(math.max(min, get() - step))
		end
		show()
		changed()
		return true
	end
	widget.refresh = show
	show()
end

local function onToggle(toggle, fn)
	connect(toggle, {
		onCheckChange = function(widget, checked)
			if not filling then
				fn(checked)
			end
		end,
	})
end

local function setToggle(toggle, on)
	toggle:setChecked(on and true or false)
	toggle:setText(on and tr("On") or tr("Off"))
end

-- the picture of a slot: a spell's icon or an item with how many the character carries
local function showSlot(slotWidget, kind, value)
	local item, spell = slotWidget:getChildById("item"), slotWidget:getChildById("spell")
	item:setVisible(kind == "item" and (value or 0) > 0)
	spell:setVisible(false)
	if kind == "item" and value and value > 0 then
		item:setItemId(value)
		local p = player()
		item:setItemCount(p and p:getInventoryCount(value, 0) or 0)
	elseif kind == "spell" then
		local info = Spells and Spells.getSpellByWords and Spells.getSpellByWords(value)
		if info and info.clientId then
			spell:setImageClip(Spells.getImageClip(info.clientId))
			spell:setVisible(true)
		end
	end
end

-- the choices of a slot list, for this character's vocation: spells by level, then items by level
local function choices(spellKind, itemList)
	local p = player()
	local vocation = p and p:getVocation() or previewVocation or 0
	local spells, items = {}, {}
	for words, spell in pairs(HelperData.spells) do
		if spell.kind == spellKind and fitsVocation(spell.vocations, vocation) then
			table.insert(spells, { text = spell.name, key = choiceKey("spell", words), level = spell.level })
		end
	end
	for id, entry in pairs(itemList or {}) do
		if fitsVocation(entry.vocations, vocation) then
			table.insert(items, { text = entry.name, key = choiceKey("item", id), level = entry.level or 0 })
		end
	end
	local function byLevel(a, b)
		if a.level ~= b.level then
			return a.level < b.level
		end
		return a.text < b.text
	end
	table.sort(spells, byLevel)
	table.sort(items, byLevel)
	local all = {}
	for _, c in ipairs(spells) do
		table.insert(all, c)
	end
	for _, c in ipairs(items) do
		table.insert(all, c)
	end
	return all
end

local function fillCombo(combo, placeholder, list, current)
	combo:clearOptions()
	combo:addOption(placeholder, NONE)
	for _, c in ipairs(list) do
		combo:addOption(c.text, c.key)
	end
	combo:setCurrentOptionByData(current, true)
	if combo:getCurrentOption() == nil or current == NONE then
		combo.currentIndex = 1
		combo:setText(placeholder)
	end
end

-- ------------------------------------------------------------------------------------------- the slot lists
local function moveSlot(list, from, to)
	if to < 1 or to > #list then
		return
	end
	list[from], list[to] = list[to], list[from]
	changed()
end

local function slotRow(parent, listName, index, placeholder, conditionText, numbers)
	local row = g_ui.createWidget("HelperSlotRow", parent)
	local function data()
		if listName == "caster" then
			return settings.caster.slots[index]
		end
		return settings[listName][index]
	end
	onToggle(row.enabled, function(checked)
		local slot = data()
		local empty = (listName == "mana" and (slot.value or 0) == 0) or (listName ~= "mana" and slot.kind == NONE)
		if checked and empty then
			setToggle(row.enabled, false) -- nothing chosen yet
			return
		end
		if checked and listName == "caster" and not ensureRules(function()
			slot.on = true
			changed()
		end) then
			setToggle(row.enabled, false)
			return
		end
		slot.on = checked
		changed()
	end)
	row.action.onOptionChange = function(_, _, key)
		if filling then
			return
		end
		local slot = data()
		local kind, value = parseChoice(key)
		if listName == "mana" then
			slot.value = kind == "item" and value or 0
		else
			slot.kind, slot.value = kind, kind == NONE and 0 or value
		end
		if listName == "heal" then
			slot.percent = kind == "item" and DEFAULT_POTION_PERCENT or DEFAULT_SPELL_PERCENT
		end
		slot.on = kind ~= NONE and slot.on
		changed()
	end
	setupStepper(row.amount, numbers.min, numbers.max, numbers.step, numbers.suffix, function()
		return data()[numbers.field]
	end, function(value)
		data()[numbers.field] = value
	end)
	row.condition:setText(conditionText)
	if listName == "mana" then
		row.up:setVisible(false)
		row.down:setVisible(false)
	else
		local list = function()
			return listName == "caster" and settings.caster.slots or settings[listName]
		end
		row.up.onClick = function()
			moveSlot(list(), index, index - 1)
		end
		row.down.onClick = function()
			moveSlot(list(), index, index + 1)
		end
	end
	row.placeholder = placeholder
	row.listName = listName
	row.index = index
	return row
end

local function fillSlotRow(row, slot, list)
	local kind = row.listName == "mana" and (slot.value > 0 and "item" or NONE) or slot.kind
	local value = slot.value
	setToggle(row.enabled, slot.on)
	fillCombo(row.action, row.placeholder, list, choiceKey(kind, value))
	showSlot(row.slot, kind, value)
	row.amount.refresh()
	row.up:setEnabled(row.index > 1)
	row.down:setEnabled(row.index < (row.listName == "caster" and SLOTS.caster or SLOTS[row.listName]))
	if row.listName == "caster" then
		local entry = kind == "spell" and HelperData.spells[value] or (kind == "item" and HelperData.runes[value])
		local single = not entry or entry.aim == "target"
		row.amount:setVisible(not single)
		row.condition:setText(entry and single and tr("At Target") or tr("Monsters"))
		row.condition:setVisible(entry ~= nil and entry ~= false)
	end
end

-- ------------------------------------------------------------------------------------------- the tabs
local function toolRow(parent, name, note, onChange)
	local row = g_ui.createWidget("HelperToolRow", parent)
	row.name:setText(name)
	row.note:setText(note or "")
	onToggle(row.enabled, onChange)
	return row
end

local function addRightControl(row, style, width)
	local widget = g_ui.createWidget(style, row)
	widget:setWidth(width)
	widget:addAnchor(AnchorRight, "parent", AnchorRight)
	widget:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
	widget:setMarginRight(6)
	return widget
end

local function lines(panel, texts, style)
	for _, text in ipairs(texts) do
		g_ui.createWidget(style or "LunarisText", panel):setText(text)
	end
end

local function buildHealing()
	local panel = g_ui.createWidget("HelperHealingPanel")
	for i = 1, SLOTS.heal do
		rows.heal[i] = slotRow(panel.healSlots, "heal", i, tr("Choose a Spell or Potion"), tr("Below"), { min = PERCENT_MIN, max = PERCENT_MAX, step = PERCENT_STEP, suffix = "%", field = "percent" })
	end
	for i = 1, SLOTS.mana do
		rows.mana[i] = slotRow(panel.manaSlots, "mana", i, tr("Choose a Potion"), tr("Below"), { min = PERCENT_MIN, max = PERCENT_MAX, step = PERCENT_STEP, suffix = "%", field = "percent" })
	end
	return panel
end

local function buildSupplies()
	local panel = g_ui.createWidget("HelperSuppliesPanel")
	tools.haste = toolRow(panel.tools, tr("Haste"), tr("Outside protection zones"), function(checked)
		settings.haste.on = checked and settings.haste.words ~= NONE
		changed()
	end)
	tools.hasteChoice = addRightControl(tools.haste, "LunarisCombo", 196)
	tools.hasteChoice.onOptionChange = function(_, _, key)
		if filling then
			return
		end
		local kind, value = parseChoice(key)
		settings.haste.words = kind == "spell" and value or NONE
		settings.haste.on = settings.haste.on and settings.haste.words ~= NONE
		changed()
	end
	tools.ring = toolRow(panel.tools, tr("Keep a Ring On"), "", function(checked)
		settings.ring.on = checked and settings.ring.itemId > 0
		changed()
	end)
	local wear = addRightControl(tools.ring, "LunarisDarkButton", 150)
	wear:setText(tr("Use the Ring I Wear"))
	wear.onClick = function()
		local p = player()
		local ring = p and p:getInventoryItem(InventorySlotFinger)
		if ring then
			settings.ring.itemId = ring:getId()
			changed()
		end
	end
	tools.food = toolRow(panel.tools, tr("Eat Food"), "", function(checked)
		settings.food.on = checked
		changed()
	end)
	tools.gold = toolRow(panel.tools, tr("Change Gold"), tr("Stacks of exactly 100 gold or platinum, in open backpacks"), function(checked)
		settings.gold.on = checked
		changed()
	end)
	tools.skin = toolRow(panel.tools, tr("Skin Corpses"), tr("Obsidian knife: minotaurs, lizards, dragons and more"), function(checked)
		settings.skin.on = checked
		changed()
	end)
	tools.stake = toolRow(panel.tools, tr("Stake Corpses"), tr("Blessed wooden stake: demons and vampires"), function(checked)
		settings.stake.on = checked
		changed()
	end)
	showSlot(tools.gold.slot, "item", HelperData.gold.platinum)
	showSlot(tools.skin.slot, "item", 5908)
	showSlot(tools.stake.slot, "item", 5942)
	return panel
end

local function buildTraining()
	local panel = g_ui.createWidget("HelperTrainingPanel")
	tools.training = toolRow(panel.tools, tr("Exercise Training"), tr("Starts the next weapon when one runs out"), function(checked)
		settings.training.on = checked and settings.training.weapon > 0
		changed()
		startTraining()
	end)
	panel.weapon.onOptionChange = function(_, _, key)
		if filling then
			return
		end
		local kind, value = parseChoice(key)
		settings.training.weapon = kind == "item" and value or 0
		settings.training.on = settings.training.on and settings.training.weapon > 0
		changed()
		startTraining()
	end
	lines(panel.howLines, {
		tr("1. Stand in a protection zone next to an exercise dummy."),
		tr("    (Distance and magic weapons: the dummy in sight.)"),
		tr("2. Turn on Exercise Training and pick the weapon."),
		tr("3. The Helper starts it, and the next one of the same kind"),
		tr("    when the server says the weapon has disappeared."),
		tr("It never walks to a dummy. Training keeps you online."),
	})
	panels.training = panel
	return panel
end

local ORDER_TEXT = { nearest = "Nearest", health = "Lowest Health", battle = "Battle List Order" }
local function buildTargeting()
	local panel = g_ui.createWidget("HelperTargetingPanel")
	tools.target = toolRow(panel.tools, tr("Auto-Target"), tr("Attacks the monsters around you while you play"), function(checked)
		if checked and not ensureRules(function()
			settings.target.on = true
			changed()
		end) then
			setToggle(tools.target.enabled, false)
			return
		end
		settings.target.on = checked
		changed()
	end)
	tools.target.slot:setVisible(false)
	tools.target.name:addAnchor(AnchorLeft, "enabled", AnchorRight)
	tools.orderButtons = {}
	for _, order in ipairs(ORDERS) do
		local button = g_ui.createWidget("LunarisTabBarButton", panel.order)
		button:setText(tr(ORDER_TEXT[order]))
		button:setWidth(button:getTextSize().width + 26)
		button.onClick = function()
			settings.target.order = order
			changed()
		end
		tools.orderButtons[order] = button
	end
	local function add()
		local name = panel.ignoreName:getText():lower():gsub("^%s+", ""):gsub("%s+$", "")
		if name ~= "" and #settings.target.ignore < IGNORE_MAX and not table.contains(settings.target.ignore, name) then
			table.insert(settings.target.ignore, name)
			changed()
		end
		panel.ignoreName:setText("")
	end
	panel.ignoreAdd.onClick = add
	panel.ignoreName.onKeyPress = function(_, keyCode)
		if keyCode == KeyEnter then
			add()
			return true
		end
		return false
	end
	lines(panel.alwaysLines, {
		tr("Only monsters you can reach. Never players, NPCs or summons."),
		tr("Stays on one monster until it dies or gets away."),
		tr("Keeps a monster you picked yourself."),
		tr("Leaves a hurt monster another player stands next to."),
	})
	panels.targeting = panel
	return panel
end

local function buildCaster()
	local panel = g_ui.createWidget("HelperCasterPanel")
	onToggle(panel.casterEnabled, function(checked)
		if checked and not ensureRules(function()
			settings.caster.on = true
			changed()
		end) then
			setToggle(panel.casterEnabled, false)
			return
		end
		settings.caster.on = checked
		changed()
	end)
	setupStepper(panel.keepMana, KEEP_MANA_MIN, KEEP_MANA_MAX, 5, "%", function()
		return settings.caster.keepMana
	end, function(value)
		settings.caster.keepMana = value
	end)
	onToggle(panel.turnToAim, function(checked)
		settings.caster.turn = checked
		changed()
	end)
	for i = 1, SLOTS.caster do
		rows.caster[i] = slotRow(panel.attackSlots, "caster", i, tr("Choose a Spell or Rune"), tr("Monsters"), { min = MONSTERS_MIN, max = MONSTERS_MAX, step = 1, suffix = "", field = "monsters" })
	end
	panels.caster = panel
	return panel
end

local function buildSettings()
	local panel = g_ui.createWidget("HelperSettingsPanel")
	panel.pauseRow.changeKey.onClick = function()
		startKeyCapture(panel.pauseRow.pauseKey)
	end
	tools.reconnect = toolRow(panel.tools, tr("Reconnect"), tr("After a lost connection; for every character on this computer"), function(checked)
		g_settings.set("autoReconnect", checked)
		g_settings.save()
	end)
	tools.reconnect.slot:setVisible(false)
	tools.reconnect.name:addAnchor(AnchorLeft, "enabled", AnchorRight)
	tools.status = toolRow(panel.tools, tr("On-Screen Status"), tr("Shows On, Paused or Away on the game screen"), function(checked)
		g_settings.set(STATUS_SETTING, checked)
		g_settings.save()
		refreshState()
	end)
	tools.status.slot:setVisible(false)
	tools.status.name:addAnchor(AnchorLeft, "enabled", AnchorRight)
	local function section(title, texts)
		local label = g_ui.createWidget("LunarisSectionTitle", panel.infoLines)
		label:setText(title)
		if panel.infoLines:getChildCount() > 1 then
			label:setMarginTop(10)
		end
		lines(panel.infoLines, texts)
	end
	section(tr("When You Are Away"), {
		tr("After 5 minutes: attacking, haste, gold and skinning stop."),
		tr("After 15 minutes: everything stops but training."),
	})
	section(tr("Where It Waits"), {
		tr("Protection zones: no attacking and no haste."),
		tr("Arenas: the whole Helper waits, healing too."),
	})
	section(tr("Rules"), {
		tr("The Helper helps you play; it never plays for you."),
		tr("Cavebots and other bot programs are banned."),
	})
	panels.settings = panel
	return panel
end

-- ------------------------------------------------------------------------------------------- filling and refreshing
local TRAINING_STATUS = {
	training = "Training on an exercise dummy.",
	next = "Starting the next weapon.",
	noWeapon = "No exercise weapon of this kind left.",
	noDummy = "No exercise dummy in reach.",
	noAnswer = "The dummy did not answer: use the weapon once yourself.",
	refused = "The server refused: stand closer, in a protection zone.",
	stopped = "Training stopped.",
}

local function fillTools()
	local p = player()
	setToggle(tools.haste.enabled, settings.haste.on)
	fillCombo(tools.hasteChoice, tr("Choose a Spell"), choices("haste"), settings.haste.words ~= NONE and choiceKey("spell", settings.haste.words) or NONE)
	showSlot(tools.haste.slot, settings.haste.words ~= NONE and "spell" or NONE, settings.haste.words)
	setToggle(tools.ring.enabled, settings.ring.on)
	showSlot(tools.ring.slot, settings.ring.itemId > 0 and "item" or NONE, settings.ring.itemId)
	tools.ring.note:setText(settings.ring.itemId > 0 and tr("Put back on when the ring slot is empty") or tr("Wear the ring, then press the button"))
	setToggle(tools.food.enabled, settings.food.on)
	local nextFood
	for _, id in ipairs(HelperData.foods) do
		if p and p:getInventoryCount(id, 0) > 0 then
			nextFood = id
			break
		end
	end
	showSlot(tools.food.slot, nextFood and "item" or NONE, nextFood or 0)
	if nextFood then
		tools.food.note:setText(tr("When hungry. You carry food for it."))
	else
		tools.food.note:setText(tr("When hungry. You carry no food it eats."))
	end
	setToggle(tools.gold.enabled, settings.gold.on)
	setToggle(tools.skin.enabled, settings.skin.on)
	setToggle(tools.stake.enabled, settings.stake.on)
	-- training: the weapons this character carries, and the chosen one
	setToggle(tools.training.enabled, settings.training.on)
	local weapons = {}
	for id, weapon in pairs(HelperData.exerciseWeapons) do
		local count = p and p:getInventoryCount(id, 0) or 0
		if count > 0 or id == settings.training.weapon then
			table.insert(weapons, { text = weapon.name, key = choiceKey("item", id), level = 0 })
		end
	end
	table.sort(weapons, function(a, b)
		return a.text < b.text
	end)
	fillCombo(panels.training.weapon, tr("Choose a Weapon"), weapons, settings.training.weapon > 0 and choiceKey("item", settings.training.weapon) or NONE)
	showSlot(tools.training.slot, settings.training.weapon > 0 and "item" or NONE, settings.training.weapon)
	local carried = settings.training.weapon > 0 and p and p:getInventoryCount(settings.training.weapon, 0) or 0
	panels.training.weaponCount:setText(settings.training.weapon > 0 and string.format("%d carried", carried) or "")
	-- targeting
	setToggle(tools.target.enabled, settings.target.on)
	for order, button in pairs(tools.orderButtons) do
		button:setChecked(settings.target.order == order)
	end
	panels.targeting.ignoreList:destroyChildren()
	for _, name in ipairs(settings.target.ignore) do
		local chip = g_ui.createWidget("LunarisDarkButton", panels.targeting.ignoreList)
		chip:setText(name:gsub("(%a)([%w']*)", function(a, b)
			return a:upper() .. b
		end) .. "   x")
		chip:setTooltip(tr("Remove"))
		chip.onClick = function()
			table.removevalue(settings.target.ignore, name)
			changed()
		end
	end
	-- caster
	setToggle(panels.caster.casterEnabled, settings.caster.on)
	panels.caster.keepMana.refresh()
	setToggle(panels.caster.turnToAim, settings.caster.turn)
	-- settings
	setToggle(tools.reconnect.enabled, g_settings.getBoolean("autoReconnect", false))
	setToggle(tools.status.enabled, g_settings.getBoolean(STATUS_SETTING, true))
	if not capturingKey then
		panels.settings.pauseRow.pauseKey:setText(pauseKeyText())
	end
end

function refreshWindow()
	if not window or not settings then
		return
	end
	filling = true
	local ok, err = pcall(function()
		local healList = choices("heal", HelperData.healthPotions)
		for i, row in ipairs(rows.heal) do
			fillSlotRow(row, settings.heal[i], healList)
		end
		local manaList = choices("none", HelperData.manaPotions)
		for i, row in ipairs(rows.mana) do
			fillSlotRow(row, settings.mana[i], manaList)
		end
		local attackList = choices("attack", HelperData.runes)
		for i, row in ipairs(rows.caster) do
			fillSlotRow(row, settings.caster.slots[i], attackList)
		end
		fillTools()
	end)
	filling = false
	if not ok then
		g_logger.error("[helpers] window: " .. tostring(err))
	end
	refreshState()
end

-- the state: footer, top-bar icon, the status button on the game screen
function refreshState()
	local state = settings and (anyOn() and helperState() or (paused and "paused" or "off")) or "off"
	local text, color = tr(STATE_TEXT[state] or STATE_TEXT.on), STATE_COLOR[state] or STATE_COLOR.on
	if window then
		window.footer.status:setText(text)
		window.footer.status:setColor(color)
		window.footer.pauseHint:setText(tr("Pause Key") .. ": " .. pauseKeyText())
		window.footer.pauseButton:setText(paused and tr("Resume Helper") or tr("Pause Helper"))
	end
	if topButton then
		topButton:setIcon(STATE_ICON[state] or "/images/lunaris/helper_waiting")
		topButton:setTooltip(text .. " (" .. pauseKeyText() .. ")")
	end
	if statusButton then
		statusButton:setText(text)
		statusButton:setColor(color)
		statusButton:setVisible(g_game.isOnline() and g_settings.getBoolean(STATUS_SETTING, true) and anyOn())
	end
	if window and panels.training then
		local status = training.active and "training" or training.status
		panels.training.trainingStatus:setText(tr(TRAINING_STATUS[status] or "Not training."))
	end
end

local lastState
function onHelperTick()
	local state = helperState()
	if state ~= lastState then
		lastState = state
		refreshState()
	end
end

-- ------------------------------------------------------------------------------------------- the rules note, the key
-- the first time attacking is turned on (auto-target or the Caster), the player reads what the Helper may do
function ensureRules(onAccept)
	if g_settings.getBoolean(RULES_SETTING, false) then
		return true
	end
	if rulesWindow then
		rulesWindow:destroy()
	end
	rulesWindow = g_ui.createWidget("HelperRulesWindow", rootWidget)
	rulesWindow.windowTitle:setText(tr("Before You Turn On Attacking"))
	lines(rulesWindow.lines, {
		tr("The Helper attacks monsters only while you play."),
		tr("It stops after 5 minutes without keyboard or mouse,"),
		tr("in protection zones and in arenas."),
		tr("It never walks and never attacks players."),
		tr("Bots, cavebots and other programs stay banned."),
	})
	rulesWindow.closeButton.onClick = function()
		rulesWindow:destroy()
		rulesWindow = nil
	end
	rulesWindow.cancel.onClick = rulesWindow.closeButton.onClick
	rulesWindow.ok.onClick = function()
		g_settings.set(RULES_SETTING, true)
		g_settings.save()
		rulesWindow:destroy()
		rulesWindow = nil
		onAccept()
	end
	rulesWindow:show()
	rulesWindow:raise()
	rulesWindow:focus()
	return false
end

-- "Change Key": the next key pressed becomes the pause key (Esc keeps the old one); saved with the client's keys
function startKeyCapture(label)
	if capturingKey then
		return
	end
	capturingKey = true
	label:setText(tr("Press a Key"))
	local function finish()
		capturingKey = false
		disconnect(window, { onKeyDown = window.captureKey })
		window:ungrabKeyboard()
		refreshWindow()
	end
	window.captureKey = function(_, keyCode, modifiers)
		if keyCode == KeyEscape then
			finish()
			return true
		end
		if keyCode == KeyShift or keyCode == KeyCtrlCmd or keyCode == KeyAltOpt or keyCode == KeyControl or keyCode == KeyMeta then
			return true
		end
		local combo = determineKeyComboDesc(keyCode, modifiers)
		local used = false
		for _, mode in ipairs({ CHAT_MODE.ON, CHAT_MODE.OFF }) do
			if Keybind.isKeyComboUsed(combo, PAUSE_CATEGORY, PAUSE_ACTION, mode) then
				used = true
			end
		end
		if used then
			label:setText(combo .. " " .. tr("is taken"))
			return true
		end
		for _, mode in ipairs({ CHAT_MODE.ON, CHAT_MODE.OFF }) do
			Keybind.setPrimaryActionKey(PAUSE_CATEGORY, PAUSE_ACTION, Keybind.currentPreset, combo, mode)
		end
		finish()
		return true
	end
	connect(window, { onKeyDown = window.captureKey })
	window:grabKeyboard()
end

-- ------------------------------------------------------------------------------------------- show, pause, API
function show(tabName)
	if not window then
		window = g_ui.displayUI("helpers")
		window.windowTitle:setText(tr("Helper"))
		window.closeButton.onClick = hide
		window.tabBar:setContentWidget(window.tabContent)
		window.tabBar:addTab(tr("Healing"), buildHealing())
		window.tabBar:addTab(tr("Supplies"), buildSupplies())
		window.tabBar:addTab(tr("Training"), buildTraining())
		window.tabBar:addTab(tr("Targeting"), buildTargeting())
		window.tabBar:addTab(tr("Caster"), buildCaster())
		window.tabBar:addTab(tr("Settings"), buildSettings())
	end
	if tabName then
		local tab = window.tabBar:getTab(tr(tabName))
		if tab then
			window.tabBar:selectTab(tab)
		end
	end
	refreshWindow()
	window:show()
	window:raise()
	window:focus()
	if topButton then
		topButton:setOn(true)
	end
	if not refreshEvent then
		refreshEvent = cycleEvent(function()
			if window and window:isVisible() then
				refreshState()
			end
		end, 1000)
	end
end

function hide()
	if window then
		window:hide()
	end
	if topButton then
		topButton:setOn(false)
	end
	if refreshEvent then
		removeEvent(refreshEvent)
		refreshEvent = nil
	end
end

function toggle()
	if window and window:isVisible() then
		hide()
	else
		show()
	end
end

function togglePause()
	paused = not paused
	presenceTouch()
	refreshState()
end

-- for tests: set("heal" | "mana" | "haste" | "ring", { enabled, action, percent / itemId }) as with the first Helper
-- (the first heal and mana slot), or set(key, values) for any part of the settings
function set(key, values)
	if not settings or type(values) ~= "table" then
		return false
	end
	if key == "heal" or key == "mana" then
		local slot = settings[key][1]
		if values.enabled ~= nil then
			slot.on = values.enabled
		end
		if values.percent ~= nil then
			slot.percent = values.percent
		end
		if values.action ~= nil then
			local id = tonumber(values.action)
			if key == "mana" then
				slot.value = id or 0
			elseif id then
				slot.kind, slot.value = "item", id
			else
				slot.kind, slot.value = "spell", tostring(values.action)
			end
		end
	elseif key == "haste" and (values.action ~= nil or values.enabled ~= nil) then
		if values.action ~= nil then
			settings.haste.words = tostring(values.action)
		end
		if values.enabled ~= nil then
			settings.haste.on = values.enabled
		end
	elseif key == "ring" and (values.itemId ~= nil or values.enabled ~= nil) then
		if values.itemId ~= nil then
			settings.ring.itemId = values.itemId
		end
		if values.enabled ~= nil then
			settings.ring.on = values.enabled
		end
	elseif type(settings[key]) == "table" then
		for k, v in pairs(values) do
			settings[key][k] = v
		end
	else
		return false
	end
	cleanSettings()
	saveSettings()
	if key == "training" then
		startTraining()
	end
	refreshWindow()
	return true
end

-- for tests: one slot of "heal", "mana" or "caster"
function setSlot(list, index, values)
	local slots = list == "caster" and settings and settings.caster.slots or (settings and settings[list])
	if not slots or not slots[index] then
		return false
	end
	for k, v in pairs(values) do
		slots[index][k] = v
	end
	cleanSettings()
	saveSettings()
	refreshWindow()
	return true
end

function get()
	if not settings then
		return nil
	end
	local copy = copyTable(settings)
	copy.state = helperState()
	copy.paused = paused
	copy.inPvpZone = inPvpZone
	copy.trainingState = copyTable(training)
	copy.awayMillis = presenceAwayMillis()
	return copy
end

-- for tests: shorter away limits (seconds); players always have 5 and 15 minutes
function setAwayLimits(attackSeconds, allSeconds)
	awayAttackMillis = math.floor((tonumber(attackSeconds) or 300) * 1000)
	awayAllMillis = math.floor((tonumber(allSeconds) or 900) * 1000)
end

-- for pictures without logging in (deploy/ltc/login-shot.ps1 -Lua "modules.game_lunaris_helpers.preview('Healing')"):
-- the window with an Elite Knight's sample settings; in the game it is the character's own window
function preview(tabName)
	if not g_game.isOnline() then
		previewVocation = 11
		settings = settingsFrom({
			heal = {
				{ on = true, kind = "spell", value = "exura gran ico", percent = 35 },
				{ on = true, kind = "item", value = 23375, percent = 55 },
				{ on = true, kind = "spell", value = "exura ico", percent = 85 },
				{ on = false, kind = "item", value = 7643, percent = 70 },
			},
			mana = { { on = true, value = 237, percent = 30 } },
			haste = { on = true, words = "utani tempo hur" },
			ring = { on = true, itemId = 3052 },
			food = { on = true },
			gold = { on = true },
			skin = { on = true },
			training = { on = true, weapon = 35279 },
			target = { on = true, order = "nearest", ignore = { "rat", "cave rat", "rabbit" } },
			caster = { on = true, keepMana = 30, turn = true, slots = {
				{ on = true, kind = "spell", value = "exori gran", monsters = 3 },
				{ on = true, kind = "spell", value = "exori", monsters = 2 },
				{ on = true, kind = "spell", value = "exori ico" },
				{ on = true, kind = "item", value = 3191, monsters = 4 },
			} },
		})
	end
	show(tabName)
end

-- ------------------------------------------------------------------------------------------- start and stop
local function onGameStart()
	previewVocation = nil
	if window then
		window:destroy() -- a preview window from the login screen
		window = nil
		rows = { heal = {}, mana = {}, caster = {} }
		tools, panels = {}, {}
	end
	loadSettings()
	engineStart()
	presenceWatchGame()
	if not statusButton and modules.game_interface then
		statusButton = g_ui.createWidget("HelperStatusButton", modules.game_interface.getMapPanel())
		statusButton:setId("helperStatus")
		statusButton.onClick = togglePause
	end
	lastState = nil
	refreshState()
end

local function onGameEnd()
	engineStop()
	hide()
	if rulesWindow then
		rulesWindow:destroy()
		rulesWindow = nil
	end
	if statusButton then
		statusButton:destroy()
		statusButton = nil
	end
	if window then
		window:destroy()
		window = nil
		rows = { heal = {}, mana = {}, caster = {} }
		tools, panels = {}, {}
	end
	unloadSettings()
end

function init()
	g_ui.importStyle("helper_styles")
	engineInit()
	presenceStart()
	connect(g_game, { onGameStart = onGameStart, onGameEnd = onGameEnd })
	if modules.client_topmenu then
		topButton = modules.client_topmenu.addRightGameToggleButton("lunarisHelpersButton", tr("Helper"), "/images/lunaris/helper_on", toggle)
	end
	Keybind.new(PAUSE_CATEGORY, PAUSE_ACTION, PAUSE_DEFAULT, "")
	Keybind.bind(PAUSE_CATEGORY, PAUSE_ACTION, {
		{
			type = KEY_DOWN,
			callback = togglePause,
		},
	})
	if g_game.isOnline() then
		onGameStart()
	end
end

function terminate()
	disconnect(g_game, { onGameStart = onGameStart, onGameEnd = onGameEnd })
	onGameEnd()
	engineTerminate()
	presenceStop()
	Keybind.delete(PAUSE_CATEGORY, PAUSE_ACTION)
	if topButton then
		topButton:destroy()
		topButton = nil
	end
end
