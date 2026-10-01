-- LunarisOT's built-in helpers for the Lunaris Client (D6): auto-heal, auto-mana, auto-haste and keep-a-ring-on. They
-- only do what the player's own hotkeys do (say a spell, use a potion on yourself, put on a ring) and never walk,
-- target, attack or loot (no cavebot, no targeting: D6). At most one action a second, which is the game's own rhythm for
-- spells and potions; the server checks every action as usual (D22: the server stays the authority).
-- Settings are kept per character in the client's settings (g_settings, node "lunaris_helpers").

local DEFAULTS = {
	heal = { enabled = false, action = "", percent = 50 },
	mana = { enabled = false, action = "268", percent = 30 }, -- 268: mana potion
	haste = { enabled = false, action = "utani hur" },
	ring = { enabled = false, itemId = 0 },
}
local MIN_PERCENT, MAX_PERCENT = 10, 90
-- 1.1 s between actions: the game allows one healing spell or potion a second, and a gap of exactly 1 s sometimes
-- arrives early ("You are exhausted.", seen in the feasibility run)
local TICK, ACTION_GAP, RING_GAP = 200, 1100, 2000

local window, button
-- tests set modules.game_lunaris_helpers.debugLog = true to log every action the helpers take
debugLog = false
local settings
local tickEvent
local nextAction, nextRing = 0, 0

local function copy(t)
	local c = {}
	for k, v in pairs(t) do
		c[k] = type(v) == "table" and copy(v) or v
	end
	return c
end

local function clampPercent(p)
	return math.max(MIN_PERCENT, math.min(MAX_PERCENT, math.floor(tonumber(p) or 50)))
end

local function characterKey()
	local player = g_game.getLocalPlayer()
	return player and player:getName() or "?"
end

function load()
	local all = g_settings.getNode("lunaris_helpers") or {}
	settings = copy(DEFAULTS)
	for key, value in pairs(all[characterKey()] or {}) do
		if settings[key] and type(value) == "table" then
			for k, v in pairs(value) do
				settings[key][k] = v
			end
		end
	end
	settings.heal.percent = clampPercent(settings.heal.percent)
	settings.mana.percent = clampPercent(settings.mana.percent)
end

function save()
	local all = g_settings.getNode("lunaris_helpers") or {}
	all[characterKey()] = settings
	g_settings.setNode("lunaris_helpers", all)
	g_settings.save()
end

-- a spell's words, or a number = the item to use on yourself (as a hotkey does: from any backpack)
local function perform(action)
	local player = g_game.getLocalPlayer()
	action = tostring(action or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if action == "" or not player then
		return false
	end
	if debugLog then
		g_logger.warning('[helpers] ' .. action)
	end
	local itemId = tonumber(action)
	if itemId then
		g_game.useInventoryItemWith(itemId, player, -1)
	else
		g_game.talk(action)
	end
	return true
end

local function below(value, max, percent)
	return max > 0 and value * 100 < max * percent
end

function tick()
	tickEvent = scheduleEvent(tick, TICK)
	local player = g_game.getLocalPlayer()
	if not g_game.isOnline() or not player or player:isDead() or not settings then
		return
	end
	local now = g_clock.millis()
	if now >= nextAction then
		if settings.heal.enabled and below(player:getHealth(), player:getMaxHealth(), settings.heal.percent) then
			if perform(settings.heal.action) then
				nextAction = now + ACTION_GAP
				return
			end
		end
		if settings.mana.enabled and below(player:getMana(), player:getMaxMana(), settings.mana.percent) then
			if perform(settings.mana.action) then
				nextAction = now + ACTION_GAP
				return
			end
		end
		-- haste only outside protection zones, and only when it ran out
		if settings.haste.enabled and not player:hasState(PlayerStates.Haste) and not player:hasState(PlayerStates.Pz) then
			if perform(settings.haste.action) then
				nextAction = now + ACTION_GAP
				return
			end
		end
	end
	if settings.ring.enabled and now >= nextRing and (tonumber(settings.ring.itemId) or 0) > 0 and not player:getInventoryItem(InventorySlotFinger) then
		g_game.equipItemId(tonumber(settings.ring.itemId), 0)
		nextRing = now + RING_GAP
	end
end

local function fillWindow()
	if not window or not settings then
		return
	end
	window:recursiveGetChildById("healEnabled"):setChecked(settings.heal.enabled)
	window:recursiveGetChildById("healAction"):setText(settings.heal.action)
	window:recursiveGetChildById("healPercent"):setValue(settings.heal.percent)
	window:recursiveGetChildById("manaEnabled"):setChecked(settings.mana.enabled)
	window:recursiveGetChildById("manaAction"):setText(settings.mana.action)
	window:recursiveGetChildById("manaPercent"):setValue(settings.mana.percent)
	window:recursiveGetChildById("hasteEnabled"):setChecked(settings.haste.enabled)
	window:recursiveGetChildById("hasteAction"):setText(settings.haste.action)
	window:recursiveGetChildById("ringEnabled"):setChecked(settings.ring.enabled)
	window:recursiveGetChildById("ringItem"):setText(tostring(settings.ring.itemId or 0))
end

-- the ring the character wears now becomes the one to keep on
function useCurrentRing()
	local player = g_game.getLocalPlayer()
	local ring = player and player:getInventoryItem(InventorySlotFinger)
	if ring then
		window:recursiveGetChildById("ringItem"):setText(tostring(ring:getId()))
	end
end

function apply()
	if not window then
		return
	end
	settings.heal.enabled = window:recursiveGetChildById("healEnabled"):isChecked()
	settings.heal.action = window:recursiveGetChildById("healAction"):getText()
	settings.heal.percent = clampPercent(window:recursiveGetChildById("healPercent"):getValue())
	settings.mana.enabled = window:recursiveGetChildById("manaEnabled"):isChecked()
	settings.mana.action = window:recursiveGetChildById("manaAction"):getText()
	settings.mana.percent = clampPercent(window:recursiveGetChildById("manaPercent"):getValue())
	settings.haste.enabled = window:recursiveGetChildById("hasteEnabled"):isChecked()
	settings.haste.action = window:recursiveGetChildById("hasteAction"):getText()
	settings.ring.enabled = window:recursiveGetChildById("ringEnabled"):isChecked()
	settings.ring.itemId = tonumber(window:recursiveGetChildById("ringItem"):getText()) or 0
	save()
	hide()
end

function show()
	if not window then
		window = g_ui.displayUI("helpers")
	end
	fillWindow()
	window:show()
	window:raise()
	window:focus()
end

function hide()
	if window then
		window:hide()
	end
end

function toggle()
	if window and window:isVisible() then
		hide()
	else
		show()
	end
end

-- for scripts and tests: LunarisHelpers.set("heal", { enabled = true, action = "exura ico", percent = 80 })
function set(key, values)
	if not settings or not settings[key] then
		return false
	end
	for k, v in pairs(values) do
		settings[key][k] = v
	end
	settings.heal.percent = clampPercent(settings.heal.percent)
	settings.mana.percent = clampPercent(settings.mana.percent)
	save()
	return true
end

function get()
	return settings and copy(settings)
end

local function onGameStart()
	load()
	nextAction, nextRing = 0, 0
	if not tickEvent then
		tick()
	end
end

local function onGameEnd()
	if tickEvent then
		removeEvent(tickEvent)
		tickEvent = nil
	end
	hide()
end

function init()
	connect(g_game, { onGameStart = onGameStart, onGameEnd = onGameEnd })
	if modules.client_topmenu then
		button = modules.client_topmenu.addRightGameToggleButton("lunarisHelpersButton", tr("Helpers (heal, mana, haste, ring)"), "/images/topbuttons/healthinfo", toggle)
	end
	if g_game.isOnline() then
		onGameStart()
	end
end

function terminate()
	disconnect(g_game, { onGameStart = onGameStart, onGameEnd = onGameEnd })
	onGameEnd()
	if window then
		window:destroy()
		window = nil
	end
	if button then
		button:destroy()
		button = nil
	end
end
