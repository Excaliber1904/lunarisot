-- The Helper's settings (D33, D43, D46, D47): one table per character, kept in the client's settings (g_settings node
-- "lunaris_helper", key "<world>/<character>"). The first Helper's settings (node "lunaris_helpers", key "<character>")
-- are moved over once, never reset. Every choice must be in the server's lists (helper_data.lua): spells the Helper may
-- say, potions, runes, exercise weapons. Nothing else is ever said or used, so no slot can say "!here" or a command.

local NODE, OLD_NODE = "lunaris_helper", "lunaris_helpers"

SLOTS = { heal = 6, mana = 2, caster = 6 }
PERCENT_MIN, PERCENT_MAX, PERCENT_STEP = 5, 95, 5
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
		food = { on = false },
		gold = { on = false },
		skin = { on = false },
		stake = { on = false },
		training = { on = false, weapon = 0 },
		target = { on = false, order = "nearest", ignore = {} },
		caster = { on = false, keepMana = 30, turn = true, slots = {} },
	}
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
		elseif r.kind == "item" and validItem(r.value, HelperData.healthPotions) then
			target.kind, target.value = "item", tonumber(r.value)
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
	s.ring.itemId = clamp(r.itemId, 0, 65535, 0)
	s.ring.on = bool(r.on) and s.ring.itemId > 0
	for _, key in ipairs({ "food", "gold", "skin", "stake" }) do
		s[key].on = type(raw[key]) == "table" and bool(raw[key].on) or false
	end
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

-- after a change from outside the window (tests): the same checks as on loading
function cleanSettings()
	if settings then
		settings = sanitize(settings)
	end
end
