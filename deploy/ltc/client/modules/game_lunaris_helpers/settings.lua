-- The Helper's settings (D33, D43, D46, D47): one table per character, kept in the client's settings (g_settings node
-- "lunaris_helper", key "<world>/<character>"). The first Helper's settings (node "lunaris_helpers", key "<character>")
-- are moved over once, never reset. Every choice must be in the server's lists (helper_data.lua): spells the Helper may
-- say, potions, runes, exercise weapons. Nothing else is ever said or used, so no slot can say "!here" or a command.

local NODE, OLD_NODE = "lunaris_helper", "lunaris_helpers"

SLOTS = { heal = 6, mana = 2, caster = 6 }
-- conditions a spell takes away, in the order the Helper cures them (D48; paralysis first: it stops walking)
CURE_KEYS = { "paralysis", "poison", "fire", "energy", "bleeding", "curse" }
PERCENT_MIN, PERCENT_MAX, PERCENT_STEP = 5, 95, 5
DEFAULT_TRAINING_PERCENT = 90
-- the low-supply warning: potions and runes below this many pieces (rings, amulets and food: none left)
LOW_COUNT_MIN, LOW_COUNT_MAX, LOW_COUNT_STEP, DEFAULT_LOW_COUNT = 5, 500, 5, 20
MONSTERS_MIN, MONSTERS_MAX = 1, 8
KEEP_MANA_MIN, KEEP_MANA_MAX = 0, 90
DEFAULT_SPELL_PERCENT, DEFAULT_POTION_PERCENT, DEFAULT_MANA_PERCENT = 70, 50, 30
ORDERS = { "nearest", "health", "battle" }
IGNORE_MAX, IGNORE_NAME_MAX = 30, 32

settings = nil -- the current character's settings (nil while offline)

local function blank()
	local s = {
		version = 2,
		heal = {},
		mana = {},
		haste = { on = false, words = "none" },
		ring = { on = false, itemId = 0 },
		food = { on = false, itemId = 0 }, -- 0: the first food carried, in the server's order
		gold = { on = false },
		skin = { on = false },
		stake = { on = false },
		training = { on = false, weapon = 0 },
		target = { on = false, order = "nearest", ignore = {} },
		caster = { on = false, keepMana = 30, turn = true, slots = {} },
		cures = {},
		shield = { on = false, words = "none" },
		amulet = { on = false, itemId = 0 },
		manaTraining = { on = false, words = "none", percent = DEFAULT_TRAINING_PERCENT },
		-- alerts (D48 round 4): they only tell, they never act; the player alarm is off until turned on
		alerts = { teamCheck = true, lowSupply = true, lowCount = DEFAULT_LOW_COUNT, playerAlarm = false },
		attackOff = false, -- the attack key: auto-target and the Caster wait while it is set
	}
	-- a cure: a spell (kind "spell", its words) or a rune (kind "item", its id), as in the heal slots
	for _, key in ipairs(CURE_KEYS) do
		s.cures[key] = { on = false, kind = "none", value = 0 }
	end
	for i = 1, SLOTS.heal do
		s.heal[i] = { on = false, kind = "none", value = 0, percent = DEFAULT_SPELL_PERCENT }
	end
	for i = 1, SLOTS.mana do
		s.mana[i] = { on = false, value = 0, percent = DEFAULT_MANA_PERCENT }
	end
	for i = 1, SLOTS.caster do
		s.caster.slots[i] = { on = false, kind = "none", value = 0, monsters = 2 }
	end
	return s
end

function copyTable(t)
	local c = {}
	for k, v in pairs(t) do
		c[k] = type(v) == "table" and copyTable(v) or v
	end
	return c
end

local function bool(value)
	return value == true or value == "true"
end

local function clamp(value, low, high, default)
	value = tonumber(value)
	if not value then
		return default
	end
	return math.max(low, math.min(high, math.floor(value)))
end

-- percents move in steps of 5 (an old D33 value such as 33 becomes 35)
function stepPercent(value, default)
	value = clamp(value, PERCENT_MIN, PERCENT_MAX, default)
	return math.max(PERCENT_MIN, math.min(PERCENT_MAX, math.floor((value + PERCENT_STEP / 2) / PERCENT_STEP) * PERCENT_STEP))
end

local function words(value)
	return type(value) == "string" and value:lower():gsub("^%s+", ""):gsub("%s+$", "") or ""
end

-- a spell's words if the server lists it with that kind ("heal", "haste", "attack"), else nil
function validSpell(value, kind)
	local w = words(value)
	local spell = HelperData.spells[w]
	return spell and spell.kind == kind and w or nil
end

local function validItem(value, list)
	local id = tonumber(value)
	return id and list[id] and id or nil
end

-- a ring or amulet as the Helper equips it: the id carried in a backpack (a worn ring has another id: a life ring is
-- 3052 carried, 3089 worn), or nil when it is none of the listed ones
function carriedWearable(value, list, wornList)
	local id = tonumber(value)
	if not id then
		return nil
	end
	if wornList[id] then
		id = wornList[id]
	end
	return list[id] and id or nil
end

-- a food the server lists (none of the skipped ones), or nil
function listedFood(value)
	local id = tonumber(value)
	return id and HelperData.foodNames[id] and id or nil
end

-- a spell that takes the condition away: a cure spell, or for paralysis a healing spell (every one does)
function cureSpell(value, condition)
	local w = words(value)
	local spell = HelperData.spells[w]
	local kind = condition == "paralysis" and "heal" or "cure"
	return spell and spell.kind == kind and spell.cures == condition and w or nil
end

-- a rune that takes the condition away: the antidote rune for poison, a healing rune for paralysis
function cureRune(value, condition)
	local id = tonumber(value)
	local rune = id and (HelperData.cureRunes[id] or HelperData.healRunes[id])
	return rune and rune.cures == condition and id or nil
end

-- what a heal slot can hold as an item: a health potion (spirit potions too) or a healing rune
function healItem(value)
	local id = tonumber(value)
	return id and (HelperData.healthPotions[id] or HelperData.healRunes[id]) and id or nil
end

-- a mana training spell: a light spell or a healing spell (no fight, nothing is made)
function trainingSpell(value)
	local w = words(value)
	local spell = HelperData.spells[w]
	return spell and (spell.kind == "light" or spell.kind == "heal") and w or nil
end

-- checks every value (settings files are plain text a player could change): anything not in the lists is dropped
-- a numbered list in order, whether its keys are numbers or the text the settings file gives back ("1", "2")
function listOf(t)
	local keys, list = {}, {}
	for k in pairs(t) do
		if tonumber(k) then
			table.insert(keys, tonumber(k))
		end
	end
	table.sort(keys)
	for _, k in ipairs(keys) do
		table.insert(list, t[k] ~= nil and t[k] or t[tostring(k)])
	end
	return list
end

local function sanitize(raw)
	local s = blank()
	raw = type(raw) == "table" and raw or {}
	-- (the client's settings file gives numbered lists back with the numbers as text: "1", "2", ...)
	local function slot(list, i)
		local entry = type(list) == "table" and (list[i] or list[tostring(i)])
		return type(entry) == "table" and entry or {}
	end
	for i = 1, SLOTS.heal do
		local r = slot(raw.heal, i)
		local target = s.heal[i]
		target.on = bool(r.on)
		target.percent = stepPercent(r.percent, DEFAULT_SPELL_PERCENT)
		if r.kind == "spell" and validSpell(r.value, "heal") then
			target.kind, target.value = "spell", validSpell(r.value, "heal")
		elseif r.kind == "item" and healItem(r.value) then
			target.kind, target.value = "item", healItem(r.value)
		else
			target.on = false
		end
	end
	for i = 1, SLOTS.mana do
		local r = slot(raw.mana, i)
		local target = s.mana[i]
		target.percent = stepPercent(r.percent, DEFAULT_MANA_PERCENT)
		target.value = validItem(r.value, HelperData.manaPotions) or 0
		target.on = bool(r.on) and target.value > 0
	end
	local r = type(raw.haste) == "table" and raw.haste or {}
	s.haste.words = validSpell(r.words, "haste") or "none"
	s.haste.on = bool(r.on) and s.haste.words ~= "none"
	r = type(raw.ring) == "table" and raw.ring or {}
	-- (the first Helper saved the worn ring's id: it becomes the one carried)
	s.ring.itemId = carriedWearable(r.itemId, HelperData.rings, HelperData.wornRings) or 0
	s.ring.on = bool(r.on) and s.ring.itemId > 0
	for _, key in ipairs({ "food", "gold", "skin", "stake" }) do
		s[key].on = type(raw[key]) == "table" and bool(raw[key].on) or false
	end
	s.food.itemId = type(raw.food) == "table" and listedFood(raw.food.itemId) or 0
	r = type(raw.training) == "table" and raw.training or {}
	s.training.weapon = validItem(r.weapon, HelperData.exerciseWeapons) or 0
	s.training.on = bool(r.on) and s.training.weapon > 0
	r = type(raw.target) == "table" and raw.target or {}
	s.target.on = bool(r.on)
	s.target.order = table.contains(ORDERS, r.order) and r.order or "nearest"
	if type(r.ignore) == "table" then
		for _, name in ipairs(listOf(r.ignore)) do
			name = words(tostring(name))
			if name ~= "" and #name <= IGNORE_NAME_MAX and #s.target.ignore < IGNORE_MAX and not table.contains(s.target.ignore, name) then
				table.insert(s.target.ignore, name)
			end
		end
	end
	-- cures, magic shield, an amulet, mana training (D48)
	r = type(raw.cures) == "table" and raw.cures or {}
	for _, key in ipairs(CURE_KEYS) do
		local c = type(r[key]) == "table" and r[key] or {}
		local cure = s.cures[key]
		if c.kind == "spell" and cureSpell(c.value, key) then
			cure.kind, cure.value = "spell", cureSpell(c.value, key)
		elseif c.kind == "item" and cureRune(c.value, key) then
			cure.kind, cure.value = "item", cureRune(c.value, key)
		end
		cure.on = bool(c.on) and cure.kind ~= "none"
	end
	r = type(raw.shield) == "table" and raw.shield or {}
	s.shield.words = validSpell(r.words, "shield") or "none"
	s.shield.on = bool(r.on) and s.shield.words ~= "none"
	r = type(raw.amulet) == "table" and raw.amulet or {}
	s.amulet.itemId = carriedWearable(r.itemId, HelperData.amulets, HelperData.wornAmulets) or 0
	s.amulet.on = bool(r.on) and s.amulet.itemId > 0
	r = type(raw.manaTraining) == "table" and raw.manaTraining or {}
	s.manaTraining.words = trainingSpell(r.words) or "none"
	s.manaTraining.on = bool(r.on) and s.manaTraining.words ~= "none"
	s.manaTraining.percent = stepPercent(r.percent, DEFAULT_TRAINING_PERCENT)
	-- alerts and the attack key (D48 round 4); an old setting without them gets the defaults
	r = type(raw.alerts) == "table" and raw.alerts or {}
	s.alerts.teamCheck = r.teamCheck == nil and true or bool(r.teamCheck)
	s.alerts.lowSupply = r.lowSupply == nil and true or bool(r.lowSupply)
	s.alerts.lowCount = math.floor(clamp(r.lowCount, LOW_COUNT_MIN, LOW_COUNT_MAX, DEFAULT_LOW_COUNT) / LOW_COUNT_STEP + 0.5) * LOW_COUNT_STEP
	s.alerts.playerAlarm = bool(r.playerAlarm)
	s.attackOff = bool(raw.attackOff)
	r = type(raw.caster) == "table" and raw.caster or {}
	s.caster.on = bool(r.on)
	s.caster.keepMana = clamp(r.keepMana, KEEP_MANA_MIN, KEEP_MANA_MAX, 30)
	s.caster.turn = r.turn == nil and true or bool(r.turn)
	for i = 1, SLOTS.caster do
		local rs = slot(r.slots, i)
		local target = s.caster.slots[i]
		target.on = bool(rs.on)
		target.monsters = clamp(rs.monsters, MONSTERS_MIN, MONSTERS_MAX, 2)
		if rs.kind == "spell" and validSpell(rs.value, "attack") then
			target.kind, target.value = "spell", validSpell(rs.value, "attack")
		elseif rs.kind == "item" and validItem(rs.value, HelperData.runes) then
			target.kind, target.value = "item", tonumber(rs.value)
		else
			target.on = false
		end
	end
	return s
end

-- the first Helper's settings (D33): heal = { enabled, action (spell words or a potion's id), percent },
-- mana = { enabled, action (a potion's id), percent }, haste = { enabled, action }, ring = { enabled, itemId }
local function fromD33(old)
	local raw = blank()
	local heal = type(old.heal) == "table" and old.heal or {}
	local healId = tonumber(heal.action)
	if healId then
		raw.heal[1] = { on = heal.enabled, kind = "item", value = healId, percent = heal.percent }
	elseif heal.action then
		raw.heal[1] = { on = heal.enabled, kind = "spell", value = heal.action, percent = heal.percent }
	end
	local mana = type(old.mana) == "table" and old.mana or {}
	raw.mana[1] = { on = mana.enabled, value = tonumber(mana.action) or 0, percent = mana.percent }
	local haste = type(old.haste) == "table" and old.haste or {}
	raw.haste = { on = haste.enabled, words = haste.action }
	local ring = type(old.ring) == "table" and old.ring or {}
	raw.ring = { on = ring.enabled, itemId = ring.itemId }
	return sanitize(raw)
end

function characterKey()
	local name = g_game.getCharacterName()
	if not name or name == "" then
		local player = g_game.getLocalPlayer()
		name = player and player:getName() or "?"
	end
	local world = g_game.getWorldName() or ""
	return (world ~= "" and world or "?") .. "/" .. name, name
end

function loadSettings()
	local key, name = characterKey()
	local all = g_settings.getNode(NODE) or {}
	if type(all[key]) == "table" then
		settings = sanitize(all[key])
		return false
	end
	local old = (g_settings.getNode(OLD_NODE) or {})[name]
	if type(old) == "table" then
		settings = fromD33(old)
		saveSettings()
		g_logger.info(string.format("[helpers] moved the first Helper's settings of %s over", name))
		return true
	end
	settings = blank()
	return false
end

function saveSettings()
	if not settings then
		return
	end
	local key = characterKey()
	local all = g_settings.getNode(NODE) or {}
	all[key] = settings
	g_settings.setNode(NODE, all)
	g_settings.save()
end

function unloadSettings()
	settings = nil
end

-- for pictures without logging in (window.lua preview): settings from a plain table, checked as on loading
function settingsFrom(raw)
	return sanitize(raw)
end

-- ------------------------------------------------------------------------------------------- setups (D48 round 3)
-- a setup from another character or a shared text may name spells and items this vocation cannot use: they are taken
-- out (the line is emptied and turned off). Returns how many were taken out.
local function fitsVocationList(list, vocation)
	return not list or #list == 0 or table.contains(list, vocation)
end

local function spellUsable(spellWords, vocation)
	local spell = HelperData.spells[spellWords]
	return spell ~= nil and fitsVocationList(spell.vocations, vocation)
end

local function itemUsable(entry, vocation)
	return entry ~= nil and fitsVocationList(entry.vocations, vocation)
end

function fitSettings(s, vocation)
	local dropped = 0
	local function drop(slot)
		slot.kind, slot.value, slot.on = "none", 0, false
		dropped = dropped + 1
	end
	for _, slot in ipairs(s.heal) do
		if (slot.kind == "spell" and not spellUsable(slot.value, vocation)) or (slot.kind == "item" and not itemUsable(HelperData.healthPotions[slot.value] or HelperData.healRunes[slot.value], vocation)) then
			drop(slot)
		end
	end
	for _, slot in ipairs(s.mana) do
		if slot.value > 0 and not itemUsable(HelperData.manaPotions[slot.value], vocation) then
			slot.value, slot.on = 0, false
			dropped = dropped + 1
		end
	end
	for _, slot in ipairs(s.caster.slots) do
		if (slot.kind == "spell" and not spellUsable(slot.value, vocation)) or (slot.kind == "item" and not itemUsable(HelperData.runes[slot.value], vocation)) then
			drop(slot)
		end
	end
	for _, key in ipairs(CURE_KEYS) do
		local cure = s.cures[key]
		if (cure.kind == "spell" and not spellUsable(cure.value, vocation)) or (cure.kind == "item" and not itemUsable(HelperData.cureRunes[cure.value] or HelperData.healRunes[cure.value], vocation)) then
			drop(cure)
		end
	end
	for _, key in ipairs({ "haste", "shield", "manaTraining" }) do
		local part = s[key]
		if part.words ~= "none" and not spellUsable(part.words, vocation) then
			part.words, part.on = "none", false
			dropped = dropped + 1
		end
	end
	return dropped
end

-- presets: the whole Helper of this character under a name (g_settings node "lunaris_helper_presets", key
-- "<world>/<character>")
local PRESET_NODE = "lunaris_helper_presets"
PRESETS_MAX, PRESET_NAME_MAX = 10, 20

local function presetsOfCharacter()
	local all = g_settings.getNode(PRESET_NODE) or {}
	local key = characterKey()
	return all, key, type(all[key]) == "table" and all[key] or {}
end

function presetNames()
	local _, _, mine = presetsOfCharacter()
	local names = {}
	for name, preset in pairs(mine) do
		if type(preset) == "table" then
			table.insert(names, name)
		end
	end
	table.sort(names, function(a, b)
		return a:lower() < b:lower()
	end)
	return names
end

function savePreset(name)
	name = type(name) == "string" and name:gsub("^%s+", ""):gsub("%s+$", "") or ""
	if not settings or name == "" then
		return false, "Type a name for the preset."
	end
	if #name > PRESET_NAME_MAX then
		return false, string.format("A preset name has %d letters at most.", PRESET_NAME_MAX)
	end
	-- (the name is a tag in the settings file: it ends at its first ":", and a line starting with "-" is a list item and
	-- one starting with "#" or "//" a comment, which broke the whole file at the next start: the wheel review's finding
	-- (5), the client chat's review of 2026-10-06. A name starts with a letter or a digit and has no ":")
	if name:find(":", 1, true) or not name:find("^[%w\128-\255]") then
		return false, 'A preset name starts with a letter or a digit and can\'t use ":".'
	end
	local all, key, mine = presetsOfCharacter()
	if not mine[name] and #presetNames() >= PRESETS_MAX then
		return false, string.format("%d presets at most: delete one first.", PRESETS_MAX)
	end
	mine[name] = copyTable(settings)
	all[key] = mine
	g_settings.setNode(PRESET_NODE, all)
	g_settings.save()
	return true
end

function loadPreset(name)
	local _, _, mine = presetsOfCharacter()
	if not settings or type(mine[name]) ~= "table" then
		return false
	end
	useSetup(sanitize(mine[name]))
	return true
end

function deletePreset(name)
	local all, key, mine = presetsOfCharacter()
	if mine[name] == nil then
		return false
	end
	mine[name] = nil
	all[key] = mine
	g_settings.setNode(PRESET_NODE, all)
	g_settings.save()
	return true
end

-- the other characters on this computer with Helper settings ("<world>/<character>", sorted by name)
function otherCharacters()
	local all = g_settings.getNode(NODE) or {}
	local own = characterKey()
	local list = {}
	for key, value in pairs(all) do
		if key ~= own and type(value) == "table" then
			table.insert(list, key)
		end
	end
	table.sort(list, function(a, b)
		return a:lower() < b:lower()
	end)
	return list
end

-- another character's setup, checked and fitted to this vocation (nil when it is gone)
function setupOf(key, vocation)
	local all = g_settings.getNode(NODE) or {}
	if type(all[key]) ~= "table" then
		return nil
	end
	local s = sanitize(all[key])
	return s, fitSettings(s, vocation)
end

-- share as text: "LH1-" and the setup (JSON, base64). Only what is filled in is written (empty slots and unused parts
-- are left out: loading gives them their defaults), so a whole setup stays well under a Discord message (2,000 letters)
SHARE_PREFIX = "LH1-"

local function compactSetup(s)
	local c = { version = s.version }
	local function filled(list, keep)
		local out = {}
		for i, entry in ipairs(list) do
			if keep(entry) then
				out[tostring(i)] = entry
			end
		end
		return next(out) and out or nil
	end
	c.heal = filled(s.heal, function(slot)
		return slot.kind ~= "none"
	end)
	c.mana = filled(s.mana, function(slot)
		return slot.value > 0
	end)
	local slots = filled(s.caster.slots, function(slot)
		return slot.kind ~= "none"
	end)
	if slots or s.caster.on then
		c.caster = { on = s.caster.on, keepMana = s.caster.keepMana, turn = s.caster.turn, slots = slots }
	end
	local cures = {}
	for _, key in ipairs(CURE_KEYS) do
		if s.cures[key].kind ~= "none" then
			cures[key] = s.cures[key]
		end
	end
	c.cures = next(cures) and cures or nil
	for _, key in ipairs({ "haste", "shield", "manaTraining" }) do
		if s[key].words ~= "none" then
			c[key] = s[key]
		end
	end
	for _, key in ipairs({ "ring", "amulet" }) do
		if s[key].itemId > 0 then
			c[key] = s[key]
		end
	end
	if s.food.on or s.food.itemId > 0 then
		c.food = s.food
	end
	for _, key in ipairs({ "gold", "skin", "stake" }) do
		if s[key].on then
			c[key] = s[key]
		end
	end
	if s.training.weapon > 0 then
		c.training = s.training
	end
	if s.target.on or #s.target.ignore > 0 or s.target.order ~= "nearest" then
		c.target = s.target
	end
	return c
end

function shareText()
	return settings and (SHARE_PREFIX .. base64.encode(json.encode(compactSetup(settings)))) or nil
end

-- a shared text back into a setup, checked and fitted to this vocation: setup and how many lines were taken out, or
-- nil and why
function setupFromText(text, vocation)
	text = type(text) == "string" and text:gsub("%s", "") or ""
	if text:sub(1, #SHARE_PREFIX) ~= SHARE_PREFIX then
		return nil, "That is not a Helper setup."
	end
	local ok, raw = pcall(function()
		return json.decode(base64.decode(text:sub(#SHARE_PREFIX + 1)))
	end)
	if not ok or type(raw) ~= "table" then
		return nil, "That setup text is broken: copy it again."
	end
	local s = sanitize(raw)
	return s, fitSettings(s, vocation)
end

-- a setup from presets, another character or a text becomes the character's own; the alerts and the attack key are
-- the player's own and stay as they are
function useSetup(s)
	if settings then
		s.alerts = copyTable(settings.alerts)
		s.attackOff = settings.attackOff
	end
	settings = s
	saveSettings()
end

-- after a change from outside the window (tests): the same checks as on loading
function cleanSettings()
	if settings then
		settings = sanitize(settings)
	end
end
