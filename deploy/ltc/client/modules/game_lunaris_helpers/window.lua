-- The Helper's window (D47, the owner-approved design), the top-bar button, the status button on the game screen and
-- the pause key. Every change is saved at once. Choices come only from the server's lists (helper_data.lua), filtered
-- to the character's vocation.

local window, topButton, statusButton, keyHint, attackHint, supplyHint, rulesWindow
local rows = { heal = {}, mana = {}, caster = {} }
local tools = {}
local panels = {}
local refreshEvent
local filling = false
local capturingKey = false

-- what a heal slot can hold as an item (D48): health potions (spirit potions too) and healing runes
HEAL_ITEMS = {}
for id, entry in pairs(HelperData.healthPotions) do
	HEAL_ITEMS[id] = entry
end
for id, entry in pairs(HelperData.healRunes) do
	HEAL_ITEMS[id] = entry
end

local PAUSE_CATEGORY, PAUSE_ACTION, PAUSE_DEFAULT = "Helper", "Pause or Resume the Helper", "Alt+H"
-- (Ctrl+H is OTClient's Help channel; Ctrl+J is free in OTClient 4.1)
local WINDOW_CATEGORY, WINDOW_ACTION, WINDOW_DEFAULT = "Helper", "Open or Close the Helper Window", "Ctrl+J"
-- the attack key (D48): auto-target and the Caster wait, healing goes on (Alt+A is free in OTClient 4.1)
local ATTACK_CATEGORY, ATTACK_ACTION, ATTACK_DEFAULT = "Helper", "Turn Attacking On or Off", "Alt+A"
-- the game's own sounds by their audio id in the 15.11 sound catalog (data/sounds/1511): the notification the game
-- plays for sound effect 2771 (Canary's ACTION_NOTIFICATION) for the team check, the bell of 2783 (ACTION_BELL_RING)
-- for the player alarm (the APK without sounds shows the alert only)
local SOUND_NOTIFICATION, SOUND_BELL = 672, 685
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
	for _, key in ipairs({ "haste", "ring", "food", "gold", "skin", "stake", "training", "target", "shield", "amulet", "manaTraining" }) do
		if settings[key].on then
			return true
		end
	end
	for _, key in ipairs(CURE_KEYS) do
		if settings.cures[key].on then
			return true
		end
	end
	return settings.caster.on
end

-- the key a player set for an action in the client's key bindings ("" when none)
local function boundKey(category, action)
	local ok, keys = pcall(Keybind.getKeybindKeys, category, action)
	return ok and keys and keys.primary or ""
end

function pauseKeyText()
	local key = boundKey(PAUSE_CATEGORY, PAUSE_ACTION)
	return key ~= "" and key or PAUSE_DEFAULT
end

function windowKeyText()
	return boundKey(WINDOW_CATEGORY, WINDOW_ACTION)
end

function attackKeyText()
	return boundKey(ATTACK_CATEGORY, ATTACK_ACTION)
end

-- a refusal, in the game's failure line at the bottom of the game screen
local function notice(text)
	if modules.game_textmessage and g_game.isOnline() then
		modules.game_textmessage.displayFailureMessage(text)
	end
end

-- a done thing, in the game's white status line
local function inform(text)
	if modules.game_textmessage and g_game.isOnline() then
		modules.game_textmessage.displayStatusMessage(text)
	end
end

-- ------------------------------------------------------------------------------------------- alerts (D48 round 4)
lastAlert = nil -- for tests: the latest alert { kind, text, sound, file, at }
local flash -- { text, color, untilAt (or nil: until the team check is answered) }
local flashEvent, flashOn
local supplyList = {}

-- one of the game's sounds by its audio id (the sound file the client's catalog names), on the effects channel: the
-- file played, or nil and why not
local function playSound(id)
	if not g_sounds then
		return nil, "no sound system"
	end
	if not g_sounds.isAudioEnabled() then
		return nil, "audio is off"
	end
	local ok, file = pcall(g_sounds.getAudioFileNameById, id)
	if not ok or type(file) ~= "string" or file == "" then
		return nil, "no file for sound " .. id .. " (" .. tostring(file) .. ")"
	end
	-- (the catalog gives the file's name; game_things loads the catalog from /data/sounds/<client version>/)
	local path
	for _, candidate in ipairs({ string.format("/data/sounds/%d/%s", g_game.getClientVersion(), file), file }) do
		if not path and g_resources.fileExists(candidate) then
			path = candidate
		end
	end
	if not path then
		return nil, "file not found: " .. file
	end
	local channel = g_sounds.getChannel(SoundChannels.Effect)
	local played, err = false, nil
	if channel then
		played, err = pcall(channel.play, channel, path, 0, 1.0)
	end
	if not played then
		return nil, "could not play " .. path .. ": " .. tostring(err)
	end
	return path
end

local function stopFlash()
	flash = nil
	if flashEvent then
		removeEvent(flashEvent)
		flashEvent = nil
	end
	refreshState()
end

-- the status box flashes the alert's text (a team check until the player answers, a player for 5 seconds)
local function startFlash(text, color, seconds)
	flash = { text = text, color = color, untilAt = seconds and (g_clock.millis() + seconds * 1000) or nil }
	if not flashEvent then
		flashEvent = cycleEvent(function()
			local done = flash and ((flash.untilAt and g_clock.millis() > flash.untilAt) or (not flash.untilAt and not teamCheckPending()))
			if not flash or done then
				stopFlash()
				return
			end
			flashOn = not flashOn
			refreshState()
		end, 400)
	end
	refreshState()
end

-- a GM team check ("say !here"): a sound and the status box flashing until the player answers (engine.lua calls it)
function alertTeamCheck()
	if not settings or not settings.alerts.teamCheck then
		return
	end
	local file, why = playSound(SOUND_NOTIFICATION)
	lastAlert = { kind = "teamCheck", text = "Team Check: say !here", sound = SOUND_NOTIFICATION, file = file, why = why, at = g_clock.millis() }
	startFlash(tr("Team Check: say !here"), "#ff6b6b")
end

-- another player on screen (engine.lua calls it; party and guild are left out there)
function onPlayerAlarm(name)
	if not settings or not settings.alerts.playerAlarm then
		return
	end
	local file, why = playSound(SOUND_BELL)
	lastAlert = { kind = "player", text = name, sound = SOUND_BELL, file = file, why = why, at = g_clock.millis() }
	startFlash(tr("Player: %s", name), "#ffb347", 5)
end

-- supplies running low (engine.lua calls it when the list changes)
function onLowSupplies(list)
	supplyList = list or {}
	refreshState()
end

-- the attack key: auto-target and the Caster wait (or go on again); healing never stops for it
function toggleAttack()
	if not settings then
		return
	end
	settings.attackOff = not settings.attackOff
	saveSettings()
	presenceTouch()
	refreshState()
	inform(settings.attackOff and tr("Attacking off: auto-target and the Caster wait.") or tr("Attacking on."))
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

-- (B1, the owner 2026-10-14: "include the name of the spell") the pictures OTClient's own spell list lacks: TibiaWiki's
-- icons of the two lesser spells are these pictures in spell-icons-32x32. (Ultimate Healing's 0 is its real picture.)
local EXTRA_SPELL_ICONS = { ["exori infir con"] = 159, ["exori infir min"] = 160 }

local function spellIcon(words)
	local info = Spells and Spells.getSpellByWords and Spells.getSpellByWords(words)
	if info and type(info.clientId) == "number" then
		return info.clientId
	end
	return EXTRA_SPELL_ICONS[words]
end

-- a spell as the lists show it: "Light Healing (exura)"
local function spellText(words)
	local spell = HelperData.spells[words]
	return spell and (spell.name .. " (" .. words .. ")") or tostring(words)
end

-- a spell's tooltip: its name, words, mana and level, from the server's own list (nil for anything else)
local function spellTip(words)
	local spell = HelperData.spells[words]
	if not spell then
		return nil
	end
	return tr("%s\nWords: %s\nMana: %d\nLevel: %d", spell.name, words, spell.mana or 0, spell.level or 0)
end

-- the picture of a slot: a spell's icon or an item with how many the character carries. A spell's picture names it in
-- its tooltip, above the box's own hint (slotWidget.hint: what can be dragged onto it)
local function showSlot(slotWidget, kind, value)
	local item, spell = slotWidget:getChildById("item"), slotWidget:getChildById("spell")
	item:setVisible(kind == "item" and (value or 0) > 0)
	spell:setVisible(false)
	if kind == "item" and value and value > 0 then
		item:setItemId(value)
		local p = player()
		item:setItemCount(p and p:getInventoryCount(value, 0) or 0)
	elseif kind == "spell" then
		local icon = spellIcon(value)
		if icon then
			spell:setImageClip(Spells.getImageClip(icon))
			spell:setVisible(true)
		end
	end
	local tip = kind == "spell" and spellTip(value)
	if tip then
		-- (a picture box is phantom until it holds a spell: a phantom widget never shows its tooltip)
		slotWidget:setPhantom(false)
		slotWidget:setTooltip(slotWidget.hint and (tip .. "\n\n" .. slotWidget.hint) or tip)
	elseif slotWidget.hint then
		slotWidget:setTooltip(slotWidget.hint)
	else
		slotWidget:removeTooltip()
	end
end

-- a box's hint, shown as its tooltip (under a spell's name when it holds one)
local function setSlotHint(slotWidget, text)
	slotWidget.hint = text
	slotWidget:setTooltip(text)
end

-- ------------------------------------------------------------------------------------------- item boxes
-- An item dragged onto a box (from a backpack, the equipment or the floor) only tells the Helper which item to use:
-- the box notes its id and the item stays where it is. OTClient offers a drop to every widget under the mouse, top
-- first, until one takes it; the boxes and the window take every item, so a drop never reaches anything behind them.
local function draggedItem(widget)
	local thing = widget and widget.currentDragThing
	if thing and thing.isItem and thing:isItem() then
		return thing
	end
	return nil
end

local function currentVocation()
	local p = player()
	return p and p:getVocation() or previewVocation or 0
end

-- a potion or rune the character can use now (vocation, level, magic level), or false and why
local function usable(entry, what)
	local p = player()
	if not fitsVocation(entry.vocations, currentVocation()) then
		return false, tr("Your vocation cannot use this %s.", what)
	end
	if p and (entry.level or 0) > p:getLevel() then
		return false, tr("You need level %d for this %s.", entry.level, what)
	end
	if p and (entry.magicLevel or 0) > p:getMagicLevel() then
		return false, tr("You need magic level %d for this %s.", entry.magicLevel, what)
	end
	return true
end

-- accept(id) takes the item (true) or says why not (false, text); clear() is a right-click on the box
local function itemBox(slotWidget, accept, clear)
	slotWidget:setPhantom(false)
	slotWidget:setBorderColor("#f2e2b4")
	-- a gold edge while an item is dragged over the box
	slotWidget.onHoverChange = function(widget, hovered)
		local dragging = g_ui.getDraggingWidget()
		widget:setBorderWidth((hovered and dragging and draggedItem(dragging)) and 1 or 0)
	end
	local function drop(_, widget)
		slotWidget:setBorderWidth(0)
		local item = draggedItem(widget)
		if not item then
			return false
		end
		if settings then
			local ok, why = accept(item:getId())
			if ok then
				changed()
			elseif why then
				notice(why)
			end
		end
		return true
	end
	slotWidget.onDrop = drop
	slotWidget:getChildById("item").onDrop = drop
	slotWidget:getChildById("spell").onDrop = drop
	if clear then
		slotWidget.onMouseRelease = function(widget, mousePos, button)
			if button == MouseRightButton and widget:containsPoint(mousePos) and settings then
				clear()
				changed()
				return true
			end
			return false
		end
	end
end

-- the choices of a slot list, for this character's vocation: spells by level ("Name (words)"), then items by level
local function choices(spellKind, itemList)
	local p = player()
	local vocation = p and p:getVocation() or previewVocation or 0
	local spells, items = {}, {}
	for words, spell in pairs(HelperData.spells) do
		if spell.kind == spellKind and fitsVocation(spell.vocations, vocation) then
			table.insert(spells, { text = spellText(words), key = choiceKey("spell", words), level = spell.level })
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

-- the room for text in a closed choice box: its left text offset, the arrow's part of the art (image-border-right 22)
-- and a little air
local COMBO_ARROW_ROOM = 22 + 4

-- the chosen spell in a closed choice box: "Name (words)" when it fits, else the name alone; its tooltip names the spell
-- either way
local function fitChoice(combo)
	local option = combo:getCurrentOption()
	local kind, value = parseChoice(option and option.data)
	local spell = kind == "spell" and HelperData.spells[value]
	if not spell then
		combo:removeTooltip()
		return
	end
	combo:setText(option.text)
	if combo:getTextSize().width > combo:getWidth() - combo:getTextOffset().x - COMBO_ARROW_ROOM then
		combo:setText(spell.name)
	end
	combo:setTooltip(spellTip(value))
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
	fitChoice(combo)
end

-- the list under a choice box, as wide as its longest line ("Intense Wound Cleansing (exura gran ico)") and never
-- narrower than the box: OTClient's UIComboBox:onMousePress (corelib/ui/uicombobox.lua) is copied here but for the
-- width, which it sets to the box's own and so cuts longer lines
local function openChoices(combo)
	local menu
	if combo.menuScroll then
		menu = g_ui.createWidget(combo:getStyleName() .. "PopupScrollMenu")
		menu:setHeight(combo.menuHeight)
		if combo.menuScrollStep > 0 then
			menu:setScrollbarStep(combo.menuScrollStep)
		end
	else
		menu = g_ui.createWidget(combo:getStyleName() .. "PopupMenu")
	end
	menu:setId(combo:getId() .. "PopupMenu")
	for _, option in ipairs(combo.options) do
		menu:addOption(option.text, function()
			combo:setCurrentOption(option.text)
		end)
	end
	local widest = 0
	for _, line in ipairs((menu.scrollArea or menu):getChildren()) do
		widest = math.max(widest, line:getTextSize().width + line:getTextOffset().x)
	end
	local frame = menu:getPaddingLeft() + menu:getPaddingRight() + (menu.scrollBar and menu.scrollBar:getWidth() or 0)
	menu:setWidth(math.max(combo:getWidth(), widest + frame + 8))
	menu:display({ x = combo:getX(), y = combo:getY() + combo:getHeight() })
	connect(menu, {
		onDestroy = function()
			combo:setOn(false)
		end,
	})
	combo:setOn(true)
	return true
end

local function wideChoices(combo)
	combo.onMousePress = function(self)
		return openChoices(self)
	end
	return combo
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
	row:setId(listName .. "Row" .. index)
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
	-- a potion or rune dragged from a backpack onto the box fills the slot (the slot stays on or off as it was): health
	-- potions (spirit potions too) and healing runes in a heal slot, mana potions (spirit potions too) in a mana slot,
	-- attack runes in the Caster
	local KINDS = {
		heal = { list = HEAL_ITEMS, wrong = "This box takes a health potion or a healing rune.", tip = "Drag a health potion or a healing rune here." },
		mana = { list = HelperData.manaPotions, wrong = "This box takes a mana potion.", tip = "Drag a mana potion here." },
		caster = { list = HelperData.runes, wrong = "This box takes an attack rune.", tip = "Drag an attack rune here." },
	}
	local kind = KINDS[listName]
	setSlotHint(row.slot, tr(kind.tip))
	wideChoices(row.action)
	itemBox(row.slot, function(id)
		local entry = kind.list[id]
		if not entry then
			return false, tr(kind.wrong)
		end
		local isRune = HelperData.runes[id] or HelperData.healRunes[id]
		local ok, why = usable(entry, isRune and tr("rune") or tr("potion"))
		if not ok then
			return false, why
		end
		local slot = data()
		if listName == "mana" then
			slot.value = id
		else
			if listName == "heal" and slot.kind ~= "item" then
				slot.percent = DEFAULT_POTION_PERCENT
			end
			slot.kind, slot.value = "item", id
		end
		return true
	end)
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
local function toolRow(parent, id, name, note, onChange)
	local row = g_ui.createWidget("HelperToolRow", parent)
	row:setId(id)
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

-- the width of a tool row's choice box: the room its notes leave ("A healing spell or rune takes it away" ends 15 px
-- before it, measured by the Helper suite), wide enough for every cure and haste spell's "Name (words)" but Cure
-- Electrification's
local TOOL_CHOICE_WIDTH = 240

-- a choice box on the right of a tool row that picks a spell (haste, magic shield, a cure): set(words) saves it
local function spellChoice(row, set)
	local combo = wideChoices(addRightControl(row, "LunarisCombo", TOOL_CHOICE_WIDTH))
	combo.onOptionChange = function(_, _, key)
		if filling then
			return
		end
		local kind, value = parseChoice(key)
		set(kind == "spell" and value or NONE)
		changed()
	end
	return combo
end

-- the spells, then the runes, that take a condition away, for this character's vocation
local function cureChoices(key)
	local runes = {}
	for id, rune in pairs(HelperData.cureRunes) do
		if rune.cures == key then
			runes[id] = rune
		end
	end
	for id, rune in pairs(HelperData.healRunes) do
		if rune.cures == key then
			runes[id] = rune
		end
	end
	local list = {}
	for _, choice in ipairs(choices(key == "paralysis" and "heal" or "cure", runes)) do
		local kind, value = parseChoice(choice.key)
		local spell = kind == "spell" and HelperData.spells[value]
		if kind == "item" or (spell and spell.cures == key) then
			table.insert(list, choice)
		end
	end
	return list
end

-- the mana training spells for this character's vocation: light spells, then healing spells
local function trainingChoices()
	local list = choices("light")
	for _, choice in ipairs(choices("heal")) do
		table.insert(list, choice)
	end
	return list
end

-- the "Use the ... I Wear" button and the drag box of a ring or amulet row
local function wearableRow(row, slotId, list, wornList, part, buttonText, needText, wrongText)
	local wear = addRightControl(row, "LunarisDarkButton", 164)
	wear:setId(part == "ring" and "wearRing" or "wearAmulet")
	wear:setText(buttonText)
	wear.onClick = function()
		local p = player()
		local worn = p and p:getInventoryItem(slotId)
		-- (a worn ring or amulet can have another id than the same one in a backpack: the Helper equips the one carried)
		local carried = worn and carriedWearable(worn:getId(), list, wornList)
		if carried then
			settings[part].itemId = carried
			changed()
		else
			notice(needText)
		end
	end
	itemBox(row.slot, function(id)
		local carried = carriedWearable(id, list, wornList)
		if not carried then
			return false, wrongText
		end
		settings[part].itemId = carried
		return true
	end, function()
		settings[part].itemId = 0
		settings[part].on = false
	end)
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

-- cures (D48): one line per condition; a line shows only when the character's vocation has a spell for it
local CURE_TEXT = {
	paralysis = { name = "Paralysis", note = "A healing spell or rune takes it away", rune = "a healing rune" },
	poison = { name = "Poison", note = "Cure Poison, the spell or the rune", rune = "a cure poison rune" },
	fire = { name = "Burning", note = "Cure Burning takes it away" },
	energy = { name = "Electrification", note = "Cure Electrification takes it away" },
	bleeding = { name = "Bleeding", note = "Cure Bleeding takes it away" },
	curse = { name = "Curse", note = "Cure Curse takes it away" },
}
local function buildCures()
	local panel = g_ui.createWidget("HelperCuresPanel")
	tools.cures = {}
	for _, key in ipairs(CURE_KEYS) do
		local row = toolRow(panel.cureRows, key .. "CureRow", tr(CURE_TEXT[key].name), tr(CURE_TEXT[key].note), function(checked)
			local cure = settings.cures[key]
			cure.on = checked and cure.kind ~= NONE
			changed()
		end)
		-- a spell or a rune from the list, or a rune dragged onto the box
		row.choice = wideChoices(addRightControl(row, "LunarisCombo", TOOL_CHOICE_WIDTH))
		row.choice.onOptionChange = function(_, _, choice)
			if filling then
				return
			end
			local cure = settings.cures[key]
			local kind, value = parseChoice(choice)
			cure.kind, cure.value = kind, kind == NONE and 0 or value
			cure.on = cure.on and kind ~= NONE
			changed()
		end
		setSlotHint(row.slot, CURE_TEXT[key].rune and tr("Drag %s here, or choose a spell.", tr(CURE_TEXT[key].rune)) or tr("Choose the spell in the list."))
		itemBox(row.slot, function(id)
			local rune = cureRune(id, key)
			if not rune then
				return false, CURE_TEXT[key].rune and tr("This box takes %s.", tr(CURE_TEXT[key].rune)) or tr("Only a spell takes this away: choose it in the list.")
			end
			local ok, why = usable(HelperData.cureRunes[rune] or HelperData.healRunes[rune], tr("rune"))
			if not ok then
				return false, why
			end
			local cure = settings.cures[key]
			cure.kind, cure.value = "item", rune
			return true
		end)
		tools.cures[key] = row
	end
	panels.cures = panel
	return panel
end

local function buildSupplies()
	local panel = g_ui.createWidget("HelperSuppliesPanel")
	tools.haste = toolRow(panel.tools, "hasteRow", tr("Haste"), tr("Outside protection zones"), function(checked)
		settings.haste.on = checked and settings.haste.words ~= NONE
		changed()
	end)
	tools.hasteChoice = spellChoice(tools.haste, function(spellWords)
		settings.haste.words = spellWords
		settings.haste.on = settings.haste.on and spellWords ~= NONE
	end)
	-- magic shield (D48): shown only to vocations that have it
	tools.shield = toolRow(panel.tools, "shieldRow", tr("Keep Magic Shield Up"), tr("Outside protection zones"), function(checked)
		settings.shield.on = checked and settings.shield.words ~= NONE
		changed()
	end)
	tools.shieldChoice = spellChoice(tools.shield, function(spellWords)
		settings.shield.words = spellWords
		settings.shield.on = settings.shield.on and spellWords ~= NONE
	end)
	tools.ring = toolRow(panel.tools, "ringRow", tr("Keep a Ring On"), "", function(checked)
		settings.ring.on = checked and settings.ring.itemId > 0
		changed()
	end)
	wearableRow(tools.ring, InventorySlotFinger, HelperData.rings, HelperData.wornRings, "ring", tr("Use the Ring I Wear"),
		tr("Wear the ring first, or drag a ring onto the box."), tr("This box takes a ring."))
	-- an amulet (D48), like the ring
	tools.amulet = toolRow(panel.tools, "amuletRow", tr("Keep an Amulet On"), "", function(checked)
		settings.amulet.on = checked and settings.amulet.itemId > 0
		changed()
	end)
	wearableRow(tools.amulet, InventorySlotNeck, HelperData.amulets, HelperData.wornAmulets, "amulet", tr("Use the Amulet I Wear"),
		tr("Wear the amulet first, or drag an amulet onto the box."), tr("This box takes an amulet."))
	tools.food = toolRow(panel.tools, "foodRow", tr("Eat Food"), "", function(checked)
		settings.food.on = checked
		changed()
	end)
	-- a food dragged onto the box is eaten first; "Eat Any Food" (or a right-click on the box) goes back to the first
	-- food carried in the server's order
	tools.anyFood = addRightControl(tools.food, "HelperDarkButton", 164)
	tools.anyFood:setId("anyFood")
	tools.anyFood:setText(tr("Eat Any Food"))
	tools.anyFood.onClick = function()
		settings.food.itemId = 0
		changed()
	end
	itemBox(tools.food.slot, function(id)
		if not listedFood(id) then
			return false, tr("The Helper does not eat this.")
		end
		settings.food.itemId = id
		return true
	end, function()
		settings.food.itemId = 0
	end)
	tools.gold = toolRow(panel.tools, "goldRow", tr("Change Gold"), tr("Stacks of exactly 100 gold or platinum, in open backpacks"), function(checked)
		settings.gold.on = checked
		changed()
	end)
	tools.skin = toolRow(panel.tools, "skinRow", tr("Skin Corpses"), tr("Obsidian knife: minotaurs, lizards, dragons and more"), function(checked)
		settings.skin.on = checked
		changed()
	end)
	tools.stake = toolRow(panel.tools, "stakeRow", tr("Stake Corpses"), tr("Blessed wooden stake: demons and vampires"), function(checked)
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
	tools.training = toolRow(panel.tools, "trainingRow", tr("Exercise Training"), tr("Starts the next weapon when one runs out"), function(checked)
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
	setSlotHint(tools.training.slot, tr("Drag an exercise weapon here."))
	itemBox(tools.training.slot, function(id)
		if not HelperData.exerciseWeapons[id] then
			return false, tr("This box takes an exercise weapon.")
		end
		settings.training.weapon = id
		startTraining()
		return true
	end)
	-- mana training (D48): a light or healing spell while mana is above the percent, out of fights
	local row = g_ui.createWidget("HelperSlotRow", panel.manaTools)
	row:setId("manaTrainingRow")
	wideChoices(row.action)
	row.up:setVisible(false)
	row.down:setVisible(false)
	row.condition:setText(tr("Above"))
	onToggle(row.enabled, function(checked)
		settings.manaTraining.on = checked and settings.manaTraining.words ~= NONE
		changed()
	end)
	row.action.onOptionChange = function(_, _, key)
		if filling then
			return
		end
		local kind, value = parseChoice(key)
		settings.manaTraining.words = kind == "spell" and value or NONE
		settings.manaTraining.on = settings.manaTraining.on and settings.manaTraining.words ~= NONE
		changed()
	end
	setupStepper(row.amount, PERCENT_MIN, PERCENT_MAX, PERCENT_STEP, "%", function()
		return settings.manaTraining.percent
	end, function(value)
		settings.manaTraining.percent = value
	end)
	tools.manaTraining = row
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
	tools.target = toolRow(panel.tools, "targetRow", tr("Auto-Target"), tr("Attacks the monsters around you while you play"), function(checked)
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

-- ------------------------------------------------------------------------------------------- setups (D48 round 3)
local confirmWindow, lastPreset

-- a short question before the Helper's settings are replaced (the rules note's window: lines, Not Now, OK)
local function confirm(title, texts, okText, onOk)
	if confirmWindow and not confirmWindow:isDestroyed() then
		confirmWindow:destroy()
	end
	confirmWindow = g_ui.createWidget("HelperRulesWindow", rootWidget)
	confirmWindow:setId("helperConfirm")
	confirmWindow.windowTitle:setText(title)
	lines(confirmWindow.lines, texts)
	local function close()
		if confirmWindow and not confirmWindow:isDestroyed() then
			confirmWindow:destroy()
		end
		confirmWindow = nil
	end
	confirmWindow.closeButton.onClick = close
	confirmWindow.cancel.onClick = close
	confirmWindow.ok:setText(okText)
	confirmWindow.ok.onClick = function()
		close()
		onOk()
	end
	confirmWindow:show()
	confirmWindow:raise()
	confirmWindow:focus()
end

-- a whole setup becomes the character's own (from a preset, another character, a text or the suggestion)
local function applySetup(s, dropped)
	useSetup(s)
	startTraining()
	refreshWindow()
	if dropped and dropped > 0 then
		notice(tr("%d line(s) your vocation cannot use were left empty.", dropped))
	end
end

-- the suggested setup: healing, mana, cures and food for this character's vocation and level, from the spells it knows
-- and the potions, runes and food it carries; everything else stays as it is
local function suggestedSetup()
	local p = player()
	if not p or not settings then
		return nil
	end
	local vocation, level, magicLevel = p:getVocation(), p:getLevel(), p:getMagicLevel()
	local function knows(spell)
		return spell.level <= level and fitsVocation(spell.vocations, vocation) and not (spell.learn and not (knownSpells and knownSpells[spell.id]))
	end
	-- the spells of a kind it knows, the most mana first (the biggest heal, the best haste)
	local function spellsOf(kind, condition)
		local list = {}
		for spellWords, spell in pairs(HelperData.spells) do
			if spell.kind == kind and knows(spell) and (not condition or spell.cures == condition) then
				table.insert(list, { words = spellWords, mana = spell.mana })
			end
		end
		table.sort(list, function(a, b)
			if a.mana ~= b.mana then
				return a.mana > b.mana
			end
			return a.words < b.words
		end)
		return list
	end
	-- the strongest item of a list it carries and may use (the highest level asked)
	local function bestCarried(list)
		local best, bestLevel
		for id, entry in pairs(list) do
			local fits = (entry.level or 0) <= level and (entry.magicLevel or 0) <= magicLevel and fitsVocation(entry.vocations, vocation)
			if fits and p:getInventoryCount(id, 0) > 0 and (not best or (entry.level or 0) > bestLevel or ((entry.level or 0) == bestLevel and id > best)) then
				best, bestLevel = id, entry.level or 0
			end
		end
		return best
	end
	local s = copyTable(settings)
	-- heal slots: the biggest healing spell for emergencies (40%), the best potion carried (50%), the next spell for
	-- every day (70%)
	for i = 1, SLOTS.heal do
		s.heal[i] = { on = false, kind = NONE, value = 0, percent = DEFAULT_SPELL_PERCENT }
	end
	local n = 0
	local function addHeal(kind, value, percent)
		n = n + 1
		s.heal[n] = { on = true, kind = kind, value = value, percent = percent }
	end
	local heals = spellsOf("heal")
	if heals[1] then
		addHeal("spell", heals[1].words, heals[2] and 40 or 60)
	end
	local potion = bestCarried(HelperData.healthPotions)
	if potion then
		addHeal("item", potion, 50)
	end
	if heals[2] then
		addHeal("spell", heals[2].words, 70)
	end
	-- mana: the best mana potion carried, below 30%
	for i = 1, SLOTS.mana do
		s.mana[i] = { on = false, value = 0, percent = DEFAULT_MANA_PERCENT }
	end
	local manaPotion = bestCarried(HelperData.manaPotions)
	if manaPotion then
		s.mana[1] = { on = true, value = manaPotion, percent = DEFAULT_MANA_PERCENT }
	end
	-- cures: the cheapest spell for each condition (paralysis: the cheapest healing spell), else a rune carried
	for _, key in ipairs(CURE_KEYS) do
		local list = key == "paralysis" and spellsOf("heal") or spellsOf("cure", key)
		local cheapest = list[#list]
		if cheapest then
			s.cures[key] = { on = true, kind = "spell", value = cheapest.words }
		else
			local runes = {}
			for id, rune in pairs(HelperData.cureRunes) do
				if rune.cures == key then
					runes[id] = rune
				end
			end
			for id, rune in pairs(HelperData.healRunes) do
				if rune.cures == key then
					runes[id] = rune
				end
			end
			local rune = bestCarried(runes)
			s.cures[key] = rune and { on = true, kind = "item", value = rune } or { on = false, kind = NONE, value = 0 }
		end
	end
	-- haste: the best haste spell it knows (on or off as before); food on when it carries a food the Helper eats
	local hastes = spellsOf("haste")
	if hastes[1] then
		s.haste = { on = settings.haste.on, words = hastes[1].words }
	end
	s.food.on = nextFood(p) ~= nil
	return settingsFrom(s)
end

local function buildSetups()
	local panel = g_ui.createWidget("HelperSetupsPanel")
	local function presetNameText()
		return (panel.presetName:getText():gsub("^%s+", ""):gsub("%s+$", ""))
	end
	panel.presetSave.onClick = function()
		local name = presetNameText()
		local ok, why = savePreset(name)
		if ok then
			lastPreset = name
			inform(tr("Preset %s saved.", name))
		else
			notice(why)
		end
		refreshWindow()
	end
	panel.presetDelete.onClick = function()
		local name = presetNameText()
		if deletePreset(name) then
			panel.presetName:setText("")
			inform(tr("Preset %s deleted.", name))
		else
			notice(tr("Type the name of a preset to delete it."))
		end
		refreshWindow()
	end
	panel.suggest.onClick = function()
		confirm(tr("Suggested Setup"), {
			tr("This fills healing, mana, cures and food"),
			tr("for your vocation and level."),
			tr("What is there now is replaced; attacking"),
			tr("stays as it is. Save a preset first to keep it."),
		}, tr("Fill It"), function()
			local s = suggestedSetup()
			if s then
				applySetup(s)
				inform(tr("Suggested setup filled in."))
			end
		end)
	end
	panel.copyButton.onClick = function()
		local option = panel.copySource:getCurrentOption()
		local key = option and option.data
		if not key or key == NONE then
			notice(tr("Choose a character first."))
			return
		end
		confirm(tr("Copy from a Character"), {
			tr("Your whole Helper becomes a copy of"),
			option.text .. ".",
			tr("Spells and items your vocation cannot use"),
			tr("are left out."),
		}, tr("Copy"), function()
			local p = player()
			local s, dropped = setupOf(key, p and p:getVocation() or 0)
			if s then
				applySetup(s, dropped)
				inform(tr("Copied from %s.", option.text))
			end
		end)
	end
	panel.shareCopy.onClick = function()
		local text = shareText()
		if text then
			g_window.setClipboardText(text)
			inform(tr("Your setup is on the clipboard (%d letters).", #text))
		end
	end
	panel.sharePaste.onClick = function()
		pasteSetup(g_window.getClipboardText())
	end
	panels.setups = panel
	return panel
end

-- a shared setup text (from the clipboard): checked, then used once the player says so
function pasteSetup(text)
	local p = player()
	local s, dropped = setupFromText(text, p and p:getVocation() or 0)
	if not s then
		notice(tr(dropped))
		return false
	end
	confirm(tr("Paste a Setup"), {
		tr("Your whole Helper becomes the setup"),
		tr("from the clipboard."),
		tr("Spells and items your vocation cannot use"),
		tr("are left out."),
	}, tr("Use It"), function()
		applySetup(s, dropped)
		inform(tr("Setup pasted."))
	end)
	return true
end

-- presets as buttons (the one in use gold) and the characters to copy from
local function fillSetups()
	local panel = panels.setups
	panel.presetList:destroyChildren()
	for _, name in ipairs(presetNames()) do
		local chip = g_ui.createWidget("LunarisTabBarButton", panel.presetList)
		chip:setId("preset:" .. name)
		chip:setText(name)
		chip:setChecked(name == lastPreset)
		chip:setTooltip(tr("Switch to this preset"))
		chip.onClick = function()
			if loadPreset(name) then
				lastPreset = name
				panel.presetName:setText(name)
				startTraining()
				refreshWindow()
				inform(tr("Preset %s in use.", name))
			end
		end
	end
	local current = panel.copySource:getCurrentOption()
	local chosen = current and current.data or NONE
	panel.copySource:clearOptions()
	panel.copySource:addOption(tr("Choose a Character"), NONE)
	for _, key in ipairs(otherCharacters()) do
		local world, name = key:match("^(.-)/(.+)$")
		panel.copySource:addOption(name and (name .. " (" .. world .. ")") or key, key)
	end
	panel.copySource:setCurrentOptionByData(chosen, true)
end

local function buildSettings()
	local panel = g_ui.createWidget("HelperSettingsPanel")
	panel.pauseRow.changeKey.onClick = function()
		startKeyCapture(panel.pauseRow.pauseKey, PAUSE_CATEGORY, PAUSE_ACTION)
	end
	panel.windowRow.changeKey.onClick = function()
		startKeyCapture(panel.windowRow.windowKey, WINDOW_CATEGORY, WINDOW_ACTION)
	end
	panel.attackRow.changeKey.onClick = function()
		startKeyCapture(panel.attackRow.attackKey, ATTACK_CATEGORY, ATTACK_ACTION)
	end
	-- an on/off line without a picture
	local function switchRow(id, name, note, onChange)
		local row = toolRow(panel.tools, id, name, note, onChange)
		row.slot:setVisible(false)
		row.name:addAnchor(AnchorLeft, "enabled", AnchorRight)
		return row
	end
	tools.reconnect = switchRow("reconnectRow", tr("Reconnect"), tr("After a lost connection; for every character on this computer"), function(checked)
		g_settings.set("autoReconnect", checked)
		g_settings.save()
	end)
	tools.status = switchRow("statusRow", tr("On-Screen Status"), tr("Shows On, Paused or Away on the game screen"), function(checked)
		g_settings.set(STATUS_SETTING, checked)
		g_settings.save()
		refreshState()
	end)
	-- alerts (D48): they only tell, they never act
	tools.teamCheck = switchRow("teamCheckRow", tr("Team-Check Alert"), tr("A sound and a flashing status when a GM asks you to say !here"), function(checked)
		settings.alerts.teamCheck = checked
		changed()
	end)
	tools.lowSupply = switchRow("lowSupplyRow", tr("Low-Supply Warning"), tr("Under the status: potions and runes below the number"), function(checked)
		settings.alerts.lowSupply = checked
		changed()
	end)
	tools.lowCount = addRightControl(tools.lowSupply, "LunarisStepper", 96)
	setupStepper(tools.lowCount, LOW_COUNT_MIN, LOW_COUNT_MAX, LOW_COUNT_STEP, "", function()
		return settings.alerts.lowCount
	end, function(value)
		settings.alerts.lowCount = value
	end)
	tools.playerAlarm = switchRow("playerAlarmRow", tr("Player Alarm"), tr("A bell when another player comes on screen; party and guild left out"), function(checked)
		settings.alerts.playerAlarm = checked
		changed()
	end)
	local title = g_ui.createWidget("LunarisSectionTitle", panel.infoLines)
	title:setText(tr("Good to Know"))
	lines(panel.infoLines, {
		tr("5 minutes away: attacking, haste, gold and skinning stop."),
		tr("15 minutes away: everything stops but training."),
		tr("Protection zones: no attacking or haste. Arenas: all of it waits."),
		tr("The Helper helps you play. Bots and cavebots are banned."),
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
	-- magic shield: only for the vocations that have it (or when it was chosen before)
	local shields = choices("shield")
	tools.shield:setVisible(#shields > 0 or settings.shield.words ~= NONE)
	setToggle(tools.shield.enabled, settings.shield.on)
	fillCombo(tools.shieldChoice, tr("Choose a Spell"), shields, settings.shield.words ~= NONE and choiceKey("spell", settings.shield.words) or NONE)
	showSlot(tools.shield.slot, settings.shield.words ~= NONE and "spell" or NONE, settings.shield.words)
	-- the ring and the amulet: the chosen one (the id carried in a backpack)
	for _, part in ipairs({ { key = "ring", list = HelperData.rings, what = "ring", one = "a ring" }, { key = "amulet", list = HelperData.amulets, what = "amulet", one = "an amulet" } }) do
		local row, id = tools[part.key], settings[part.key].itemId
		setToggle(row.enabled, settings[part.key].on)
		showSlot(row.slot, id > 0 and "item" or NONE, id)
		row.note:setText(id > 0 and tr("Put back on when the %s slot is empty", part.what) or tr("Drag %s here, or use the one you wear", part.one))
		local entry = part.list[id]
		row.slot:setTooltip(entry and tr("%s. Drag another %s here; right-click to clear.", entry.name, part.what) or tr("Drag %s here.", part.one))
	end
	-- food: the chosen one while it lasts, else the first carried in the server's order
	setToggle(tools.food.enabled, settings.food.on)
	local chosen = settings.food.itemId
	local eats = p and nextFood(p) or nil
	local shown = chosen > 0 and chosen or eats
	showSlot(tools.food.slot, (shown and shown > 0) and "item" or NONE, shown or 0)
	local note
	if not p then
		-- (the picture preview on the login screen: no character, nothing carried)
		note = chosen > 0 and tr("When hungry: %s", HelperData.foodNames[chosen]) or tr("When hungry: the first food you carry")
	elseif chosen > 0 and eats == chosen then
		note = tr("When hungry: %s", HelperData.foodNames[chosen])
	elseif chosen > 0 and eats then
		note = tr("None left: eats %s instead", HelperData.foodNames[eats])
	elseif eats then
		note = tr("When hungry: %s (the first carried)", HelperData.foodNames[eats])
	elseif chosen > 0 then
		note = tr("None left, and no other food it eats")
	else
		note = tr("When hungry. You carry no food it eats.")
	end
	tools.food.note:setText(note)
	tools.food.slot:setTooltip(chosen > 0 and tr("%s. Drag another food here; right-click to eat any food.", HelperData.foodNames[chosen]) or tr("Drag a food here to eat that one first."))
	tools.anyFood:setEnabled(chosen > 0)
	setToggle(tools.gold.enabled, settings.gold.on)
	setToggle(tools.skin.enabled, settings.skin.on)
	setToggle(tools.stake.enabled, settings.stake.on)
	-- cures: the spells of this vocation for each condition (a line without any is hidden)
	for _, key in ipairs(CURE_KEYS) do
		local row, cure = tools.cures[key], settings.cures[key]
		local list = cureChoices(key)
		row:setVisible(#list > 0 or cure.kind ~= NONE)
		setToggle(row.enabled, cure.on)
		fillCombo(row.choice, CURE_TEXT[key].rune and tr("Choose a Spell or Rune") or tr("Choose a Spell"), list, choiceKey(cure.kind, cure.value))
		showSlot(row.slot, cure.kind, cure.value)
	end
	-- mana training
	local trainingRow, trainingSettings = tools.manaTraining, settings.manaTraining
	setToggle(trainingRow.enabled, trainingSettings.on)
	fillCombo(trainingRow.action, tr("Choose a Spell"), trainingChoices(), trainingSettings.words ~= NONE and choiceKey("spell", trainingSettings.words) or NONE)
	showSlot(trainingRow.slot, trainingSettings.words ~= NONE and "spell" or NONE, trainingSettings.words)
	trainingRow.amount.refresh()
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
	setToggle(tools.teamCheck.enabled, settings.alerts.teamCheck)
	setToggle(tools.lowSupply.enabled, settings.alerts.lowSupply)
	tools.lowCount.refresh()
	setToggle(tools.playerAlarm.enabled, settings.alerts.playerAlarm)
	if not capturingKey then
		panels.settings.pauseRow.pauseKey:setText(pauseKeyText())
		local windowKey, attackKey = windowKeyText(), attackKeyText()
		panels.settings.windowRow.windowKey:setText(windowKey ~= "" and windowKey or tr("None"))
		panels.settings.attackRow.attackKey:setText(attackKey ~= "" and attackKey or tr("None"))
	end
end

function refreshWindow()
	if not window or not settings then
		return
	end
	filling = true
	local ok, err = pcall(function()
		local healList = choices("heal", HEAL_ITEMS)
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
		fillSetups()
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
	local windowKey = windowKeyText()
	if window then
		window.footer.status:setText(text)
		window.footer.status:setColor(color)
		window.footer.pauseHint:setText(tr("Pause: %s", pauseKeyText()) .. (windowKey ~= "" and ("     " .. tr("Window: %s", windowKey)) or ""))
		window.footer.pauseButton:setText(paused and tr("Resume Helper") or tr("Pause Helper"))
	end
	if topButton then
		topButton:setIcon(STATE_ICON[state] or "/images/lunaris/helper_waiting")
		topButton:setTooltip(text .. " (" .. tr("Pause: %s", pauseKeyText()) .. (windowKey ~= "" and (", " .. tr("Window: %s", windowKey)) or "") .. ")")
	end
	-- (an alert shows on the status box too, even when the Helper is off: a team check, a player on screen)
	local showStatus = g_game.isOnline() and g_settings.getBoolean(STATUS_SETTING, true) and (anyOn() or flash ~= nil)
	if statusButton then
		statusButton:setText(flash and flash.text or text)
		statusButton:setColor(flash and (flashOn and "#ffffff" or flash.color) or color)
		statusButton:setVisible(showStatus)
	end
	local mobile = g_platform.isMobile()
	-- under the status box: the key that opens the window (phones have no keys: a tap opens it), attacking on or off
	-- (the attack key), supplies running low
	if keyHint then
		keyHint:setText((windowKey ~= "" and not mobile) and tr("Open Helper: %s", windowKey) or tr("Open Helper"))
		keyHint:setVisible(showStatus)
	end
	if attackHint then
		local attackKey = attackKeyText()
		local attackText = settings and settings.attackOff and tr("Attacking: Off") or tr("Attacking: On")
		attackHint:setText(attackText .. ((attackKey ~= "" and not mobile) and (" (" .. attackKey .. ")") or ""))
		attackHint:setColor(settings and settings.attackOff and "#f5965a" or "#c8cde0")
		attackHint:setVisible(showStatus and settings ~= nil and (settings.target.on or settings.caster.on))
	end
	if supplyHint then
		local first = supplyList[1]
		local names = {}
		for _, entry in ipairs(supplyList) do
			table.insert(names, entry.name .. ": " .. entry.count)
		end
		supplyHint:setText(first and (tr("Low: %s %d", first.name, first.count) .. (#supplyList > 1 and tr(" and %d more", #supplyList - 1) or "")) or "")
		supplyHint:setTooltip(table.concat(names, "\n"))
		supplyHint:setVisible(showStatus and first ~= nil)
	end
	-- the lines stack under the status box (a hidden one leaves no gap)
	local above = statusButton
	for _, hint in ipairs({ keyHint, attackHint, supplyHint }) do
		if hint and above and hint:isVisible() then
			hint:breakAnchors()
			hint:addAnchor(AnchorTop, above:getId(), AnchorBottom)
			hint:addAnchor(AnchorLeft, "helperStatus", AnchorLeft)
			above = hint
		end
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

-- "Change Key": the next key pressed becomes the pause or window key (Esc keeps the old one); saved with the client's
-- keys
function startKeyCapture(label, category, action)
	if capturingKey then
		return
	end
	capturingKey = true
	label:setText(tr("Press a Key"))
	-- (it ends on the key's PRESS, the keyboard still held: a key comes as a down and then a press, and ending on the down
	-- let go of the keyboard before the press, which went on to the window, where Escape closed the Helper; the client
	-- chat's sweep, 2026-10-06)
	local endOn -- the key whose press ends the wait
	local function finish()
		capturingKey = false
		disconnect(window, { onKeyDown = window.captureKey, onKeyPress = window.capturePress })
		window:ungrabKeyboard()
		refreshWindow()
	end
	window.captureKey = function(_, keyCode, modifiers)
		if keyCode == KeyEscape then
			endOn = keyCode
			return true
		end
		if keyCode == KeyShift or keyCode == KeyCtrlCmd or keyCode == KeyAltOpt or keyCode == KeyControl or keyCode == KeyMeta then
			return true
		end
		local combo = determineKeyComboDesc(keyCode, modifiers)
		local used = false
		for _, mode in ipairs({ CHAT_MODE.ON, CHAT_MODE.OFF }) do
			if Keybind.isKeyComboUsed(combo, category, action, mode) then
				used = true
			end
		end
		if used then
			label:setText(combo .. " " .. tr("is taken"))
			return true
		end
		for _, mode in ipairs({ CHAT_MODE.ON, CHAT_MODE.OFF }) do
			Keybind.setPrimaryActionKey(category, action, Keybind.currentPreset, combo, mode)
		end
		endOn = keyCode
		return true
	end
	-- every press while it waits stays here (before the window's own Enter and Escape); the taken key's press ends it
	window.capturePress = function(_, keyCode)
		if endOn ~= nil and keyCode == endOn then
			endOn = nil
			finish()
		end
		return true
	end
	connect(window, { onKeyDown = window.captureKey, onKeyPress = window.capturePress }, true)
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
		window.tabBar:addTab(tr("Cures"), buildCures())
		window.tabBar:addTab(tr("Supplies"), buildSupplies())
		window.tabBar:addTab(tr("Training"), buildTraining())
		window.tabBar:addTab(tr("Targeting"), buildTargeting())
		window.tabBar:addTab(tr("Caster"), buildCaster())
		window.tabBar:addTab(tr("Setups"), buildSetups())
		window.tabBar:addTab(tr("Settings"), buildSettings())
		-- an item dropped on the window but not on a box: a hint, and the drop ends here
		window.onDrop = function(_, widget)
			if not draggedItem(widget) then
				return false
			end
			notice(tr("Drop it on a box: a potion, a rune, a ring, an amulet, a food or an exercise weapon."))
			return true
		end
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
				{ on = false, kind = "item", value = 3160, percent = 40 },
			},
			mana = { { on = true, value = 237, percent = 30 } },
			haste = { on = true, words = "utani tempo hur" },
			ring = { on = true, itemId = 3052 },
			amulet = { on = true, itemId = 3081 },
			food = { on = true, itemId = 3725 },
			cures = {
				paralysis = { on = true, kind = "spell", value = "exura ico" },
				poison = { on = true, kind = "item", value = 3153 },
			},
			manaTraining = { on = false, words = "utevo lux", percent = 90 },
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
		keyHint = g_ui.createWidget("HelperKeyHint", modules.game_interface.getMapPanel())
		keyHint:setId("helperKeyHint")
		keyHint:addAnchor(AnchorTop, "helperStatus", AnchorBottom)
		keyHint:addAnchor(AnchorLeft, "helperStatus", AnchorLeft)
		keyHint.onClick = toggle
		attackHint = g_ui.createWidget("HelperKeyHint", modules.game_interface.getMapPanel())
		attackHint:setId("helperAttackHint")
		attackHint:setTooltip(tr("Turn attacking on or off"))
		attackHint.onClick = toggleAttack
		supplyHint = g_ui.createWidget("HelperKeyHint", modules.game_interface.getMapPanel())
		supplyHint:setId("helperSupplyHint")
		supplyHint:setColor("#f5965a")
		supplyHint.onClick = function()
			show("Healing")
		end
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
	if confirmWindow and not confirmWindow:isDestroyed() then
		confirmWindow:destroy()
	end
	confirmWindow, lastPreset = nil, nil
	if flashEvent then
		removeEvent(flashEvent)
		flashEvent = nil
	end
	flash, supplyList = nil, {}
	for _, hint in ipairs({ keyHint, attackHint, supplyHint }) do
		if hint then
			hint:destroy()
		end
	end
	keyHint, attackHint, supplyHint = nil, nil, nil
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
	Keybind.new(WINDOW_CATEGORY, WINDOW_ACTION, WINDOW_DEFAULT, "")
	Keybind.bind(WINDOW_CATEGORY, WINDOW_ACTION, {
		{
			type = KEY_DOWN,
			callback = function()
				if g_game.isOnline() then
					toggle()
				end
			end,
		},
	})
	Keybind.new(ATTACK_CATEGORY, ATTACK_ACTION, ATTACK_DEFAULT, "")
	Keybind.bind(ATTACK_CATEGORY, ATTACK_ACTION, {
		{
			type = KEY_DOWN,
			callback = function()
				if g_game.isOnline() then
					toggleAttack()
				end
			end,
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
	Keybind.delete(WINDOW_CATEGORY, WINDOW_ACTION)
	Keybind.delete(ATTACK_CATEGORY, ATTACK_ACTION)
	if topButton then
		topButton:destroy()
		topButton = nil
	end
end
