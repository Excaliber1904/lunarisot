-- Lunaris Client: the Wheel of Destiny tab (wheel chat, D52): the wheel (wheel_canvas.lua) with the selected slice's
-- details and steps, the points by source, search, the summary and the Apply bar. Works on the draft the window keeps
-- (wheel.lua); every rule comes from wheel_model.lua and every number from wheel_data.lua or the server's message.
--
-- Input as the Standard Client (WHEEL-RESEARCH section 4): left click selects (adds nothing), right click fills or
-- empties, the - / + / Max buttons hold to repeat, Alt 1, Shift 10, Ctrl 100, Ctrl+Shift 1,000. On a phone: tap
-- selects, the chosen step and the big buttons always work, a long press is the right click. Plus: search, "Fill Path
-- Here" with its cost and level, and a spell's two slices lit together.

WheelView = {}
local V = WheelView

local state, actions, canvas, parts -- the window's state, its actions, the drawn wheel, the tab's widgets

local GOOD, WARN, BAD, QUIET = "#8fe0a0", "#f0d68a", "#f5965a", "#9aa3c0"

local function D()
	return WheelModel.data()
end

local function vocation()
	return state.draft.vocation
end

-- ------------------------------------------------------------------------------------------- what a slice is
-- the spell pair a slice belongs to (for the vocation): the entry of WheelData.spells, or nil
local function spellOf(id)
	for _, spell in ipairs(D().spells[vocation()] or {}) do
		for _, s in ipairs(spell.slots) do
			if s == id then
				return spell
			end
		end
	end
	return nil
end

local function twinOf(id)
	local spell = spellOf(id)
	if spell then
		for _, s in ipairs(spell.slots) do
			if s ~= id then
				return s
			end
		end
	end
	return nil
end

-- the full-slice perk: its name, icon and kind
function V.perk(id, voc)
	voc = voc or vocation()
	local perk = D().slots[id].full[voc] or {}
	if perk.spells then
		local spell = spellOf(id)
		local name = spell and spell.name or perk.spells[1]
		if #perk.spells > 1 then
			return { kind = "spell", name = name, icon = { glyph = "focusMastery" }, spell = spell }
		end
		return { kind = "spell", name = name, icon = { spell = perk.spells[1], fallback = "magic" }, spell = spell }
	elseif perk.instant then
		local t = WheelTexts.INSTANT[perk.instant] or { name = perk.instant, text = "" }
		return { kind = "instant", name = t.name, text = t.text, icon = { glyph = perk.instant } }
	elseif perk.manaLeech then
		return { kind = "leech", name = tr("Mana Leech"), value = perk.manaLeech, icon = { glyph = "manaLeech" } }
	elseif perk.lifeLeech then
		return { kind = "leech", name = tr("Life Leech"), value = perk.lifeLeech, icon = { glyph = "lifeLeech" } }
	elseif perk.skill then
		return { kind = "skill", name = WheelTexts.SKILLS[perk.skill] or perk.skill, value = perk.skillValue, icon = { glyph = perk.skill } }
	elseif perk.vessel then
		return { kind = "vessel", name = tr("Vessel"), domain = perk.vessel, icon = { glyph = "vessel" } }
	end
	return { kind = "none", name = "?", icon = nil }
end

-- what each point of a slice gives, for its badges: up to two stats, in the usual order
function V.badges(id)
	local per = D().slots[id].perPoint[vocation()] or {}
	local list = {}
	for _, stat in ipairs({ "health", "mana", "capacity", "mitigation" }) do
		if per[stat] and per[stat] ~= 0 and #list < 2 then
			list[#list + 1] = stat
		end
	end
	return list
end

-- "+3 Hit Points, +1 Mana"
local function perPointText(id)
	local parts_ = {}
	local per = D().slots[id].perPoint[vocation()] or {}
	for _, stat in ipairs({ "health", "mana", "capacity", "mitigation" }) do
		local v = per[stat]
		if v and v ~= 0 then
			if stat == "mitigation" then
				parts_[#parts_ + 1] = "+" .. WheelTexts.decimal(v) .. "% " .. WheelTexts.DEDICATION[stat]
			else
				local name = (v == 1 and stat == "health") and tr("Hit Point") or WheelTexts.DEDICATION[stat]
				parts_[#parts_ + 1] = "+" .. WheelTexts.decimal(v) .. " " .. name
			end
		end
	end
	return table.concat(parts_, ", ")
end

local function spellGradeText(spell, grade)
	local values = spell.grades[grade] or {}
	local text = WheelTexts.effectText(values)
	if text == "" then
		for _, g in ipairs(spell.inScript or {}) do
			if g == grade then
				return tr("a stronger spell (its script)")
			end
		end
	end
	return text
end

-- the lines that say what a full slice gives
local function perkLines(id)
	local p = V.perk(id)
	local lines = {}
	if p.kind == "spell" and p.spell then
		local twin = twinOf(id)
		lines[#lines + 1] = { "I, one slice: " .. spellGradeText(p.spell, 1) }
		lines[#lines + 1] = { "II, both slices: also " .. spellGradeText(p.spell, 2) }
		if twin then
			lines[#lines + 1] = { "Twin slice: " .. WheelTexts.DOMAINS[D().slots[twin].domain].name .. ", lit in blue.", QUIET }
		end
	elseif p.kind == "instant" then
		lines[#lines + 1] = { p.text }
	elseif p.kind == "leech" then
		lines[#lines + 1] = { "+" .. WheelTexts.decimal(p.value) .. "% " .. p.name }
	elseif p.kind == "skill" then
		lines[#lines + 1] = { "+" .. p.value .. " " .. p.name }
	elseif p.kind == "vessel" then
		lines[#lines + 1] = { "Wakes the " .. WheelTexts.DOMAINS[p.domain].name .. " vessel a step: one more mod of its gem works." }
	end
	return lines
end

-- ------------------------------------------------------------------------------------------- amounts and rights
-- the amount one press moves: Alt 1, Shift 10, Ctrl 100, Ctrl+Shift 1,000; otherwise the chosen step
local function stepAmount()
	local ctrl, shift, alt = g_keyboard.isCtrlPressed(), g_keyboard.isShiftPressed(), g_keyboard.isAltPressed()
	if ctrl and shift then
		return 1000
	elseif ctrl then
		return 100
	elseif shift then
		return 10
	elseif alt then
		return 1
	end
	return state.step or 1
end

-- how far points may come out of a slice now: points added in this draft always; saved points only where the server
-- allows taking out (a protection zone; options 1), or in the preview
local function removableTo(id)
	if state.mode == "preview" or state.canTakeOut then
		return 0
	end
	return math.min(state.draft.slots[id], state.base.slots[id] or 0)
end

function V.canAdd(id)
	if state.mode == "readonly" then
		return 0
	end
	return (WheelModel.room(state.draft, id))
end

function V.canTake(id)
	if state.mode == "readonly" then
		return 0
	end
	return math.max(0, state.draft.slots[id] - removableTo(id))
end

-- ------------------------------------------------------------------------------------------- the canvas's view
local function highlights()
	local lit = {}
	if state.searchHits then
		for id in pairs(state.searchHits) do
			lit[id] = "search"
		end
	end
	if state.pathPreview then
		for _, id in ipairs(state.pathPreview) do
			lit[id] = "path"
		end
	end
	local sel = state.selected
	if sel then
		local twin = twinOf(sel)
		if twin then
			lit[twin] = "twin"
		end
		lit[sel] = "selected"
	end
	return lit
end

local function vesselGem(domain)
	local index = state.draft.vessels[domain]
	if index == nil then
		return nil
	end
	for _, gem in ipairs(state.server.gems or {}) do
		if gem.index == index then
			return gem
		end
	end
	return nil
end

function V.drawCanvas()
	if not canvas then
		return
	end
	local s = state.draft
	local lit = highlights()
	for id = 1, 36 do
		local slot = D().slots[id]
		local p = V.perk(id)
		local open = WheelModel.isOpen(s, id)
		-- a spell slice's grade (its pair: one full slice I, both II), for the augment marker
		local augment
		if p.kind == "spell" and p.spell then
			augment = 0
			for _, other in ipairs(p.spell.slots) do
				if WheelModel.isFull(s, other) then
					augment = augment + 1
				end
			end
		end
		canvas:setSlot(id, {
			points = s.slots[id],
			max = slot.max,
			domain = slot.domain,
			open = open and state.mode ~= "readonly" and WheelModel.unused(s) > 0,
			perk = p,
			perPoint = slot.perPoint[vocation()],
			augment = augment,
			icon = p.icon,
			iconOn = WheelModel.isFull(s, id),
			badges = V.badges(id),
			highlight = lit[id],
			hover = state.hover == id,
		})
	end
	local conviction = WheelModel.conviction(s)
	local revelation = WheelModel.revelation(s, state.extras)
	for domain = 0, 3 do
		local r = revelation[domain]
		local progress = 0
		if r.nextAt then
			local from = D().thresholds[r.stage] or 0
			progress = (r.total - from) / (r.nextAt - from)
		end
		local perk = r.perk
		local icon
		if perk then
			local spellName = (WheelTexts.REVELATION[perk.key] or {}).spell
			icon = spellName and { spell = spellName, fallback = perk.key } or { glyph = perk.key, fallback = WheelTexts.DOMAINS[domain].glyph }
		end
		local gem = vesselGem(domain)
		canvas:setCorner(domain, {
			stage = r.stage,
			progress = progress,
			revelation = perk and perk.key,
			icon = icon or { glyph = WheelTexts.DOMAINS[domain].glyph },
			gem = gem and { quality = gem.quality } or nil,
			resonance = conviction.resonance[domain],
		})
	end
	local unused = WheelModel.unused(s)
	canvas:setHub(WheelTexts.number(unused))
	canvas:nudge()
end

-- ------------------------------------------------------------------------------------------- the slice card
local function buildSliceCard(card)
	card:setClipping(true)
	local mobile = state.mobile
	local header = g_ui.createWidget("UIWidget", card)
	header:setPhantom(true)
	header:setHeight(24)
	parts.sliceIcon = g_ui.createWidget("UIWidget", header)
	parts.sliceIcon:setPhantom(true)
	parts.sliceIcon:setSize({ width = 22, height = 22 })
	parts.sliceIcon:addAnchor(AnchorLeft, "parent", AnchorLeft)
	parts.sliceIcon:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
	parts.sliceTitle = g_ui.createWidget("WheelCardTitle", header)
	parts.sliceTitle:addAnchor(AnchorLeft, "parent", AnchorLeft)
	parts.sliceTitle:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
	parts.sliceTitle:setMarginLeft(28)
	parts.sliceSub = g_ui.createWidget("WheelNoteLine", card)
	parts.slicePoints = g_ui.createWidget("WheelPair", card)
	parts.slicePoints.key:setText(tr("Points"))
	parts.sliceBar = g_ui.createWidget("WheelBar", card)
	-- what can be done here now, or why not: right under the points, never cut off
	parts.status = g_ui.createWidget("UIWidget", card)
	parts.status:setPhantom(true)
	parts.status:setLayout(UIVerticalLayout.create(parts.status))
	parts.status:getLayout():setFitChildren(true)
	parts.sliceDetails = g_ui.createWidget("UIWidget", card)
	parts.sliceDetails:setPhantom(true)
	parts.sliceDetails:setLayout(UIVerticalLayout.create(parts.sliceDetails))
	parts.sliceDetails:getLayout():setFitChildren(true)
	parts.sliceDetails:getLayout():setSpacing(1)
	-- the steps: -Max, -, +, +Max (hold to repeat) and the step size. Beside the smallest wheel on a phone the card is
	-- short: the step size goes into the steps' row (on its own row below, it fell out of the card)
	local compact = mobile and (state.size or 523) < 431
	local buttonHeight = compact and 42 or (mobile and 46 or 30)
	local stepRow = g_ui.createWidget("UIWidget", card)
	stepRow:setPhantom(true)
	stepRow:setHeight(buttonHeight)
	parts.stepRow = stepRow
	local chipRoom = 0
	if compact then
		-- the chips at the row's right (finger-wide), "Step" before them; the buttons share what is left
		parts.stepChips = WheelUI.chips(stepRow, { { 1, "1" }, { 10, "10" }, { 100, "100" } }, state.step or 1, function(step)
			state.step = step
		end, 40)
		local width = 0
		for i, chip in ipairs(parts.stepChips.buttons) do
			chip:setWidth(math.max(40, chip:getWidth()))
			width = width + chip:getWidth() + (i > 1 and 4 or 0)
		end
		parts.stepChips:setWidth(width)
		parts.stepChips:addAnchor(AnchorRight, "parent", AnchorRight)
		parts.stepChips:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
		local stepLabel = g_ui.createWidget("WheelNoteLine", stepRow)
		stepLabel:setText(tr("Step"))
		stepLabel:addAnchor(AnchorRight, "prev", AnchorLeft)
		stepLabel:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
		stepLabel:setMarginRight(6)
		chipRoom = width + 6 + stepLabel:getTextSize().width + 10
	end
	local defs = {
		{ "removeAll", tr("-Max"), function()
			actions.change(state.selected, -math.huge)
		end },
		{ "remove", "-", function()
			actions.change(state.selected, -stepAmount())
		end },
		{ "add", "+", function()
			actions.change(state.selected, stepAmount())
		end },
		{ "addAll", tr("+Max"), function()
			actions.change(state.selected, math.huge)
		end },
	}
	local inner = state.metrics.cardInner - chipRoom
	local gap = 6
	local wide = math.floor((inner - 3 * gap) * 0.29)
	local narrow = math.floor((inner - 3 * gap - 2 * wide) / 2)
	local x = 0
	for i, def in ipairs(defs) do
		local b = g_ui.createWidget("WheelStepButton", stepRow)
		b:setId(def[1] .. "Button")
		b:setText(def[2])
		local w = (i == 1 or i == 4) and wide or narrow
		b:setSize({ width = w, height = buttonHeight })
		b:addAnchor(AnchorTop, "parent", AnchorTop)
		b:addAnchor(AnchorLeft, "parent", AnchorLeft)
		b:setMarginLeft(x)
		x = x + w + gap
		if i == 1 or i == 4 then
			WheelUI.onTap(b, def[3])
		else
			WheelUI.onHold(b, def[3])
		end
		parts[def[1] .. "Button"] = b
	end
	-- (no corelib tooltip on a phone: it never shows on touch, and a phone has no Shift or Ctrl)
	if not mobile then
		parts.addButton:setTooltip(tr("Add points (hold to repeat). Shift: 10, Ctrl: 100, Ctrl+Shift: 1,000"))
		parts.removeButton:setTooltip(tr("Take points out (hold to repeat). Shift: 10, Ctrl: 100, Ctrl+Shift: 1,000"))
	end
	if compact then
		parts.chipRow = stepRow -- (one row: drawSlice shows and hides both by these names)
	else
		local chipRow = g_ui.createWidget("UIWidget", card)
		chipRow:setPhantom(true)
		chipRow:setHeight(mobile and 40 or 24)
		parts.chipRow = chipRow
		local stepLabel = g_ui.createWidget("WheelNoteLine", chipRow)
		stepLabel:setText(tr("Step"))
		stepLabel:addAnchor(AnchorLeft, "parent", AnchorLeft)
		stepLabel:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
		parts.stepChips = WheelUI.chips(chipRow, { { 1, "1" }, { 10, "10" }, { 100, "100" } }, state.step or 1, function(step)
			state.step = step
		end, mobile and 40 or 24)
		parts.stepChips:addAnchor(AnchorLeft, "parent", AnchorLeft)
		parts.stepChips:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
		parts.stepChips:setMarginLeft(40)
		parts.stepChips:setWidth(mobile and 230 or 150)
	end
	-- the path: fill every slice up to this one
	parts.pathButton = g_ui.createWidget("LunarisDarkButton", card)
	parts.pathButton:setText(tr("Fill Path Here"))
	parts.pathButton:setHeight(mobile and 44 or 26)
	WheelUI.onTap(parts.pathButton, function()
		actions.fillPath(state.selected)
	end)
	parts.pathNote = g_ui.createWidget("UIWidget", card)
	parts.pathNote:setPhantom(true)
	parts.pathNote:setLayout(UIVerticalLayout.create(parts.pathNote))
	parts.pathNote:getLayout():setFitChildren(true)
end

local function addLines(panel, list)
	panel:destroyChildren()
	for _, line in ipairs(list) do
		WheelUI.lines(panel, line[1], line[3] or "WheelLine", line[2], state.metrics.cardInner)
	end
end

-- the selected slice's status: what can be done and, if nothing, why (written out, never only a colour)
local function statusLines(id)
	local s = state.draft
	local slot = D().slots[id]
	if state.mode == "readonly" then
		return { { tr("You are looking at this wheel; only its owner can change it."), QUIET } }
	end
	if s.slots[id] > slot.max then
		return { { "Over its limit: it holds more points than it can. Take " .. (s.slots[id] - slot.max) .. " out.", BAD } }
	end
	if WheelModel.isFull(s, id) then
		local out = { { tr("Full: its perk works."), GOOD } }
		if V.canTake(id) == 0 and s.slots[id] > 0 and state.mode == "live" and not state.canTakeOut then
			out[#out + 1] = { tr("Taking saved points out needs a protection zone."), QUIET }
		end
		return out
	end
	local open, why = WheelModel.isOpen(s, id)
	if not open then
		if why == "points" then
			return { { "Locked: it needs " .. WheelTexts.number(slot.minTotal) .. " points in total; you have " .. WheelTexts.number(WheelModel.minimumTotal(s)) .. ".", BAD } }
		end
		return { { tr("Locked: fill a slice next to it first (the lit path shows the cheapest way)."), BAD } }
	end
	local room = WheelModel.room(s, id)
	if room <= 0 then
		return { { tr("Open, but you have no points left to spend."), WARN } }
	end
	return { { "Open: up to " .. WheelTexts.number(room) .. " more points here.", WARN } }
end

function V.drawSlice()
	local id = state.selected
	if not id then
		parts.sliceIcon:setVisible(false)
		parts.sliceTitle:setText(tr("Pick a Slice"))
		parts.sliceSub:setText(tr("Click a slice to see what it gives."))
		parts.slicePoints:setVisible(false)
		parts.sliceBar:setVisible(false)
		addLines(parts.sliceDetails, {
			{ tr("Start at the four slices around the moon. A slice opens when a slice next to it is full.") },
		})
		addLines(parts.status, {})
		addLines(parts.pathNote, {})
		parts.pathButton:setVisible(false)
		parts.stepRow:setVisible(true)
		parts.chipRow:setVisible(true)
		for _, key in ipairs({ "removeAllButton", "removeButton", "addButton", "addAllButton" }) do
			parts[key]:setEnabled(false)
		end
		return
	end
	local s = state.draft
	local slot = D().slots[id]
	local p = V.perk(id)
	parts.sliceIcon:setVisible(p.icon ~= nil)
	local cipFile, cipCut = nil, nil
	if WheelCip.available() then
		cipFile, cipCut = WheelCip.slice(p)
	end
	if cipFile then
		WheelCip.show(parts.sliceIcon, cipFile, cipCut, 22)
	elseif p.icon then
		WheelCanvas.setIcon(parts.sliceIcon, p.icon, 22)
	end
	parts.sliceTitle:setText(p.name)
	parts.sliceSub:setText(WheelTexts.DOMAINS[slot.domain].name .. " - " .. WheelTexts.number(slot.max) .. " points to fill")
	parts.slicePoints:setVisible(true)
	parts.slicePoints.value:setText(WheelTexts.number(s.slots[id]) .. " of " .. WheelTexts.number(slot.max))
	parts.sliceBar:setVisible(true)
	local inner = parts.sliceBar:getWidth() - 2
	parts.sliceBar.fill:setWidth(math.max(0, math.floor(inner * math.min(1, s.slots[id] / slot.max))))
	parts.sliceBar.fill:setBackgroundColor(canvas and canvas:colour(slot.domain) or "#f0d68a")
	local lines = { { "Each point: " .. perPointText(id) }, { tr("When full:"), "#f2e2b4" } }
	for _, line in ipairs(perkLines(id)) do
		lines[#lines + 1] = line
	end
	addLines(parts.sliceDetails, lines)
	addLines(parts.status, statusLines(id))
	-- the path to a locked slice: its cost and the level that gives it
	local pathLines = {}
	local showPath = false
	if state.mode ~= "readonly" and not WheelModel.isOpen(s, id) then
		local path, cost, needTotal = WheelModel.pathTo(s, id)
		if path then
			showPath = true
			local need = WheelModel.spent(s) + cost
			local fromLevels = math.max(need - s.extraPoints - s.gradeIV, needTotal - s.extraPoints)
			local level = (D().levelBase or 50) + math.ceil(fromLevels / (D().pointsPerLevel or 1))
			pathLines[#pathLines + 1] = { #path .. " slices, " .. WheelTexts.number(cost) .. " points (level " .. WheelTexts.number(level) .. ").", QUIET }
			if WheelModel.unused(s) < cost then
				pathLines[#pathLines + 1] = { "You have " .. WheelTexts.number(math.max(0, WheelModel.unused(s))) .. " to spend: it fills as far as they go.", QUIET }
			end
		end
	end
	parts.pathButton:setVisible(showPath)
	parts.stepRow:setVisible(not showPath)
	parts.chipRow:setVisible(not showPath)
	parts.pathButton:setEnabled(showPath and WheelModel.unused(s) > 0)
	addLines(parts.pathNote, pathLines)
	local canAdd, canTake = V.canAdd(id), V.canTake(id)
	parts.addButton:setEnabled(canAdd > 0)
	parts.addAllButton:setEnabled(canAdd > 0)
	parts.removeButton:setEnabled(canTake > 0)
	parts.removeAllButton:setEnabled(canTake > 0)
end

-- ------------------------------------------------------------------------------------------- points by source
function V.drawPoints()
	local card = parts.pointsPanel
	card:destroyChildren()
	local s, w = state.draft, state.server
	WheelUI.title(card, tr("Points"))
	local scrolls = 0
	for _, scroll in ipairs(w.scrolls or {}) do
		scrolls = scrolls + (scroll.points or 0)
	end
	local monk = w.monkBonus or 0
	local compact = state.metrics.compactPoints
	if compact then
		-- (beside the smaller wheel: the sources on one line under the totals)
		WheelUI.lines(card, "Levels " .. WheelTexts.number(s.points) .. ", scrolls " .. WheelTexts.number(scrolls) .. ", The Way of the Monk " .. WheelTexts.number(monk) .. ", grade IV mods " .. WheelTexts.number(s.gradeIV) .. ".", "WheelNoteLine", nil, state.metrics.cardInner)
	else
		WheelUI.pair(card, tr("From Levels"), WheelTexts.number(s.points))
		WheelUI.pair(card, tr("Promotion Scrolls"), WheelTexts.number(scrolls))
		WheelUI.pair(card, tr("The Way of the Monk"), WheelTexts.number(monk))
		WheelUI.pair(card, tr("Grade IV Mods"), WheelTexts.number(s.gradeIV))
		WheelUI.rule(card)
	end
	WheelUI.pair(card, tr("Total"), WheelTexts.number(WheelModel.available(s)), "#f2e2b4")
	WheelUI.pair(card, tr("Spent"), WheelTexts.number(WheelModel.spent(s)))
	local unused = WheelModel.unused(s)
	WheelUI.pair(card, tr("Unused"), WheelTexts.number(unused), unused < 0 and BAD or (unused > 0 and WARN or "#ffffff"))
	-- (the bar's line says it too: the compact card beside the smaller wheel has no room, and the lines ran out of it)
	if unused < 0 and not state.metrics.compactPoints then
		WheelUI.lines(card, "Your wheel holds " .. WheelTexts.number(-unused) .. " points more than you have (after losing a level). Take points out to fix it.", "WheelLine", BAD, state.metrics.cardInner)
	end
end

-- ------------------------------------------------------------------------------------------- search
local function slotWords(id)
	local p = V.perk(id)
	local words = { p.name or "" }
	if p.kind == "spell" and p.spell then
		words[#words + 1] = "spell augment"
	elseif p.kind == "vessel" then
		words[#words + 1] = "vessel gem resonance"
	end
	for stat, v in pairs(D().slots[id].perPoint[vocation()] or {}) do
		if v ~= 0 then
			words[#words + 1] = WheelTexts.DEDICATION[stat] or stat
		end
	end
	return table.concat(words, " "):lower()
end

function V.runSearch(text)
	text = (text or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
	state.search = text
	if text == "" then
		state.searchHits = nil
	else
		state.searchHits = {}
		for id = 1, 36 do
			if slotWords(id):find(text, 1, true) then
				state.searchHits[id] = true
			end
		end
	end
	actions.searchChanged(text)
end

local function buildSearchCard(card)
	WheelUI.title(card, tr("Search"))
	parts.searchField = g_ui.createWidget("LunarisTextEdit", card)
	parts.searchField:mergeStyle({ placeholder = tr("Spell, perk or stat"), ["placeholder-color"] = "#6d78b8" })
	-- (a search is a few words: a huge paste froze the client in the trim, which costs the square of its length)
	parts.searchField:setMaxLength(60)
	if state.mobile then
		parts.searchField:setHeight(40)
	end
	parts.searchField.onTextChange = function(_, text)
		if not parts then
			return
		end
		if parts.searchEvent then
			removeEvent(parts.searchEvent)
		end
		parts.searchEvent = scheduleEvent(function()
			if not parts then
				return -- (the window closed meanwhile)
			end
			parts.searchEvent = nil
			V.runSearch(text)
		end, 200)
	end
	parts.searchResult = g_ui.createWidget("WheelNoteLine", card)
	parts.searchResult:setText(tr("Lights up slices, gems and mods."))
end

function V.drawSearch(counts)
	if not parts.searchResult then
		return
	end
	if (state.search or "") == "" then
		parts.searchResult:setText(tr("Lights up slices, gems and mods."))
		parts.searchResult:setColor(QUIET)
		return
	end
	local n = 0
	for _ in pairs(state.searchHits or {}) do
		n = n + 1
	end
	local bits = { n .. (n == 1 and " slice" or " slices") }
	if counts then
		bits[#bits + 1] = counts.gems .. (counts.gems == 1 and " gem" or " gems")
		bits[#bits + 1] = counts.mods .. (counts.mods == 1 and " mod" or " mods")
	end
	parts.searchResult:setText(table.concat(bits, ", "))
	parts.searchResult:setColor((n > 0 or (counts and (counts.gems + counts.mods) > 0)) and GOOD or BAD)
end

-- ------------------------------------------------------------------------------------------- the summary
-- the mods that work now: each vessel's gem, as many of its mods as the vessel's resonance (Dormant 1, Awakened 2,
-- Radiant 3); grade: the grade each works at (its own from the server's lists, capped by the mods before it on the
-- gem: WheelModel.gemGrades), own: its own grade, capped: when the two differ
function V.activeMods(s)
	s = s or state.draft
	local conviction = WheelModel.conviction(s)
	local out = {}
	for domain = 0, 3 do
		local gem = nil
		local index = s.vessels[domain]
		if index ~= nil then
			for _, g in ipairs(state.server.gems or {}) do
				if g.index == index then
					gem = g
				end
			end
		end
		if gem then
			local resonance = conviction.resonance[domain] or 0
			local grades = WheelModel.gemGrades(gem, state.server.basicGrades, state.server.supremeGrades)
			for i, modId in ipairs(gem.mods) do
				local g = grades[i]
				out[#out + 1] = { domain = domain, gem = gem, position = i, id = modId, supreme = i == 3, grade = g.works, own = g.own, capped = g.capped, on = i <= resonance }
			end
		end
	end
	return out
end

-- a mod's effects at a grade (0-3): a list of effect tables (some basic mods differ by vocation)
function V.modEffects(id, supreme, grade, voc)
	local list = supreme and D().mods.supreme or D().mods.basic
	local mod = list[id]
	if not mod then
		return {}
	end
	local grades = mod.byVocation and mod.byVocation[voc or vocation()] or mod.grades
	return (grades or {})[(grade or 0) + 1] or {}
end

-- a mod's name for the vocation ("Fire Resistance", "Front Sweep: Critical", "Gift of Life Revelation")
function V.modName(id, supreme, voc)
	local effects = V.modEffects(id, supreme, 0, voc)
	local revelationName
	for _, e in ipairs(effects) do
		if e.kind == "revelation" then
			local perk = (D().revelation[e.domain] or {})[voc or vocation()]
			revelationName = perk and (WheelTexts.REVELATION[perk.key] or {}).name
		end
	end
	return WheelTexts.modName(effects, revelationName)
end

-- the revelation points the active gems add (revelation mastery mods), by domain
function V.revelationExtras(s)
	local extras = { [0] = 0, 0, 0, 0 }
	for _, m in ipairs(V.activeMods(s)) do
		if m.on then
			for _, e in ipairs(V.modEffects(m.id, m.supreme, m.grade)) do
				if e.kind == "revelation" and e.domain then
					extras[e.domain] = extras[e.domain] + e.value
				end
			end
		end
	end
	return extras
end

local function summaryTotals(add)
	local s = state.draft
	if WheelModel.overLimit(s) then
		-- (the server's wheel gives nothing then: a03-points-level-change.diff)
		add(tr("Over the Limit"), BAD, "WheelCardTitle")
		add("This wheel holds " .. WheelTexts.number(-WheelModel.unused(s)) .. " points more than you have (after losing a level), so it gives nothing until you take points out.", BAD)
		return
	end
	local d = WheelModel.dedication(s)
	add(tr("Dedication"), "#f2e2b4", "WheelCardTitle")
	local anyD = false
	for _, stat in ipairs({ "health", "mana", "capacity", "mitigation" }) do
		local v = d[stat]
		if v and v > 0 then
			anyD = true
			if stat == "mitigation" then
				add("+" .. WheelTexts.decimal(v) .. "% " .. WheelTexts.DEDICATION[stat])
			else
				add("+" .. WheelTexts.number(v) .. " " .. WheelTexts.DEDICATION[stat])
			end
		end
	end
	if not anyD then
		add(tr("Nothing yet: every point adds a little."), QUIET)
	end
	local c = WheelModel.conviction(s)
	add(tr("Conviction"), "#f2e2b4", "WheelCardTitle")
	local anyC = false
	for _, spell in ipairs(c.spells) do
		anyC = true
		local entry = (D().spells[s.vocation] or {})[spell.index]
		local grade = WheelTexts.ROMAN[spell.grade]
		local text = entry and spellGradeText(entry, spell.grade) or ""
		add(spell.name .. " " .. grade .. (text ~= "" and (": " .. text) or ""))
	end
	for _, key in ipairs(c.instant) do
		anyC = true
		add((WheelTexts.INSTANT[key] or { name = key }).name)
	end
	if c.leech.mana > 0 then
		anyC = true
		add("+" .. WheelTexts.decimal(c.leech.mana) .. "% " .. tr("Mana Leech"))
	end
	if c.leech.life > 0 then
		anyC = true
		add("+" .. WheelTexts.decimal(c.leech.life) .. "% " .. tr("Life Leech"))
	end
	for skill, v in pairs(c.skills) do
		anyC = true
		add("+" .. v .. " " .. (WheelTexts.SKILLS[skill] or skill))
	end
	if not anyC then
		add(tr("Nothing yet: fill a slice to get its perk."), QUIET)
	end
	add(tr("Revelation"), "#f2e2b4", "WheelCardTitle")
	local r = WheelModel.revelation(s, state.extras)
	for domain = 0, 3 do
		local x = r[domain]
		local name = WheelTexts.DOMAINS[domain].name
		local perk = x.perk and (WheelTexts.REVELATION[x.perk.key] or { name = x.perk.key }).name or "?"
		if x.stage > 0 then
			add(name .. ": " .. perk .. ", Stage " .. x.stage .. " of 3")
		else
			add(name .. ": " .. perk .. ", locked", QUIET)
		end
		if x.nextAt then
			add("   " .. WheelTexts.number(x.total) .. " of " .. WheelTexts.number(x.nextAt) .. " points for Stage " .. (x.stage + 1), QUIET)
		end
	end
	local bonus = 0
	for domain = 0, 3 do
		local stageBonus = D().stageBonus[r[domain].stage]
		if stageBonus then
			bonus = bonus + (stageBonus.damage or 0)
		end
	end
	if bonus > 0 then
		add("Stages together: +" .. bonus .. " damage and healing on every attack and heal")
	end
	add(tr("Vessels"), "#f2e2b4", "WheelCardTitle")
	for domain = 0, 3 do
		local resonance = c.resonance[domain] or 0
		local gem = nil
		local index = s.vessels[domain]
		if index ~= nil then
			for _, g in ipairs(state.server.gems or {}) do
				if g.index == index then
					gem = g
				end
			end
		end
		local text = WheelTexts.DOMAINS[domain].name .. ": " .. WheelTexts.VESSEL_STAGES[resonance]
		if gem then
			text = text .. ", " .. math.min(resonance, #gem.mods) .. " of " .. #gem.mods .. " mods work"
			local match = WheelModel.vesselBonus(gem.quality, resonance)
			if match > 0 then
				text = text .. ", +" .. match .. " damage and healing (the gem matches its vessel)"
			end
		else
			text = text .. ", no gem"
		end
		-- (a vessel with a gem in the normal colour, an empty one quiet: "gem and nil or QUIET" was QUIET for both, L16;
		-- the Quests finding (55), fixed by client chat 2, 2026-10-07)
		if gem then
			add(text)
		else
			add(text, QUIET)
		end
	end
	local mods = V.activeMods(s)
	local anyM = false
	for _, m in ipairs(mods) do
		if m.on then
			if not anyM then
				add(tr("Gem Bonuses"), "#f2e2b4", "WheelCardTitle")
				anyM = true
			end
			for _, e in ipairs(WheelTexts.shownEffects(V.modEffects(m.id, m.supreme, m.grade))) do
				add(WheelTexts.modEffectText(e), WheelTexts.isWeakness(e) and WARN or nil) -- (a weakness: more damage taken)
			end
			if m.capped then
				add("   (at Grade " .. WheelTexts.GRADES[m.grade + 1] .. ", not " .. WheelTexts.GRADES[m.own + 1] .. ": capped by the mod before it on the gem)", QUIET)
			end
		end
	end
	if anyM then
		add(WheelTexts.RESISTANCE_NOTE, QUIET)
	end
end

function V.drawSummary()
	local area = parts.summaryList
	if not area then
		return
	end
	area:destroyChildren()
	local width = state.metrics.listInner
	local function add(text, colour, style)
		style = style or "WheelLine"
		for _, line in ipairs(WheelUI.wrap(text, math.max(60, width), style)) do
			local label = g_ui.createWidget(style, area)
			label:setText(line)
			if colour then
				label:setColor(colour)
			end
		end
	end
	summaryTotals(add)
end

local function buildSummaryCard(card)
	local title = WheelUI.title(card, tr("Summary"))
	title:addAnchor(AnchorTop, "parent", AnchorTop)
	title:addAnchor(AnchorLeft, "parent", AnchorLeft)
	parts.summaryList = WheelUI.scrollList(card, 24)
end

-- ------------------------------------------------------------------------------------------- the Apply bar
local function changeText(c)
	if c.vessel ~= nil then
		return WheelTexts.DOMAINS[c.vessel].name .. " vessel"
	end
	local p = V.perk(c.slot)
	local delta = c.to - c.from
	return p.name .. " " .. (delta > 0 and "+" or "") .. WheelTexts.number(delta)
end

-- the pending line's whole text: a tooltip on a PC; on a phone (no hover, and the corelib tooltip never shows on
-- touch) a tap on the line shows it in our own card, which stays inside the screen. lines: card lines, or nil
local function setPendingFull(tooltip, lines)
	if not state.mobile then
		parts.pendingLabel:setTooltip(tooltip or "")
		return
	end
	parts.pendingLines = lines
	if parts.pendingShown and WheelUI.cardShown() then
		V.showPending() -- (kept up to date while it is open)
	else
		parts.pendingShown = false
	end
end

function V.showPending()
	if not parts or not parts.pendingLines then
		WheelUI.hideCard()
		if parts then
			parts.pendingShown = false
		end
		return
	end
	WheelUI.showCard(parts.pendingLines, parts.pendingLabel:getPosition())
	parts.pendingShown = true
end

function V.drawBar()
	local s = state.draft
	local unused = WheelModel.unused(s)
	parts.unspentLabel:setText("Unspent: " .. WheelTexts.number(unused) .. " of " .. WheelTexts.number(WheelModel.available(s)))
	parts.unspentLabel:setColor(unused < 0 and BAD or "#f2e2b4")
	local changes = WheelModel.changes(state.base, s)
	-- the preview's level sits where Apply sits in the live wheel (a character below level 51 had 0 points to plan
	-- with); the hidden Apply keeps the box's room, since Reset and Undo are anchored to its left
	local planning = state.mode == "preview" and not state.demo
	parts.applyButton:setWidth(planning and parts.levelBox:getWidth() or (state.mobile and 120 or 96))
	-- (a line only as wide as the room left of the buttons)
	local room = parts.bottomBar:getWidth() - parts.applyButton:getWidth() - parts.resetButton:getWidth() - parts.undoButton:getWidth() - 24
	local function fitted(text)
		return room > 40 and (WheelUI.fit(text, room, "WheelNoteLine")) or text
	end
	if #changes == 0 and unused < 0 then
		local line = "Take " .. WheelTexts.number(-unused) .. " points out: the wheel holds more than you have."
		local why = tr("After losing a level the wheel gives nothing until it fits your points again.")
		parts.pendingLabel:setText(fitted(line))
		parts.pendingLabel:setColor(BAD)
		setPendingFull(why, { { line, BAD }, { why } })
	elseif #changes == 0 then
		parts.pendingLabel:setText(state.applying and tr("Saving...") or tr("No changes waiting."))
		parts.pendingLabel:setColor(QUIET)
		setPendingFull(nil, nil)
	else
		local names = {}
		for i, c in ipairs(changes) do
			if i <= 2 then
				names[#names + 1] = changeText(c)
			end
		end
		local text = table.concat(names, ", ")
		if #changes > 2 then
			text = text .. " and " .. (#changes - 2) .. " more"
		end
		-- (the tooltip, or on a phone the card, lists every change: one a line, or after each other when there are many)
		parts.pendingLabel:setText(fitted("Waiting: " .. text))
		parts.pendingLabel:setColor("#dfe4f6")
		local all = {}
		for _, c in ipairs(changes) do
			all[#all + 1] = changeText(c)
		end
		local lines = { { tr("Changes Waiting"), "#f2e2b4", "WheelCardTitle" } }
		if #all <= 20 then
			for _, change in ipairs(all) do
				lines[#lines + 1] = { change }
			end
		else
			lines[#lines + 1] = { table.concat(all, ", ") }
		end
		setPendingFull(table.concat(all, "\n"), lines)
	end
	local editable = state.mode == "live"
	parts.undoButton:setEnabled(#(state.history or {}) > 0)
	parts.resetButton:setEnabled(#changes > 0)
	-- (also off while a gem action is on its way: its answer can move the gems the draft's vessels name)
	local gemBusy = actions.gemBusy and actions.gemBusy()
	parts.applyButton:setEnabled(editable and #changes > 0 and not state.applying and not gemBusy)
	parts.applyButton:setVisible(state.mode ~= "preview")
	parts.levelBox:setVisible(planning)
	if planning then
		parts.levelValue:setText("Lv " .. WheelTexts.number(state.previewLevel or 0))
		if #changes == 0 and unused >= 0 then
			parts.pendingLabel:setText(tr("A preview: nothing is saved."))
		end
	end
end

local function buildBar(bar)
	local mobile = state.mobile
	local h = mobile and 44 or 28
	-- (ids: the first-time tour points at the Apply button, and the wheel suite presses these)
	parts.applyButton = g_ui.createWidget("LunarisGoldButton", bar)
	parts.applyButton:setId("applyButton")
	parts.applyButton:setText(tr("Apply"))
	parts.applyButton:setSize({ width = mobile and 120 or 96, height = h })
	parts.applyButton:addAnchor(AnchorRight, "parent", AnchorRight)
	parts.applyButton:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
	parts.resetButton = g_ui.createWidget("LunarisDarkButton", bar)
	parts.resetButton:setId("resetButton")
	parts.resetButton:setText(tr("Reset"))
	parts.resetButton:setSize({ width = mobile and 100 or 78, height = h })
	parts.resetButton:addAnchor(AnchorRight, "prev", AnchorLeft)
	parts.resetButton:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
	parts.resetButton:setMarginRight(6)
	parts.undoButton = g_ui.createWidget("LunarisDarkButton", bar)
	parts.undoButton:setId("undoButton")
	parts.undoButton:setText(tr("Undo"))
	parts.undoButton:setSize({ width = mobile and 100 or 78, height = h })
	parts.undoButton:addAnchor(AnchorRight, "prev", AnchorLeft)
	parts.undoButton:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
	parts.undoButton:setMarginRight(6)
	parts.unspentLabel = g_ui.createWidget("WheelCardTitle", bar)
	parts.unspentLabel:addAnchor(AnchorLeft, "parent", AnchorLeft)
	parts.unspentLabel:addAnchor(AnchorTop, "parent", AnchorTop)
	parts.unspentLabel:setMarginTop(mobile and 2 or 0)
	parts.pendingLabel = g_ui.createWidget("WheelNoteLine", bar)
	parts.pendingLabel:addAnchor(AnchorLeft, "parent", AnchorLeft)
	parts.pendingLabel:addAnchor(AnchorBottom, "parent", AnchorBottom)
	parts.pendingLabel:setPhantom(false)
	if mobile then
		-- (a tap shows the whole line, every waiting change, in our own card; another tap hides it)
		WheelUI.onTap(parts.pendingLabel, function()
			if parts.pendingShown and WheelUI.cardShown() then
				WheelUI.hideCard()
				parts.pendingShown = false
			else
				V.showPending()
			end
		end)
	end
	-- the preview's level (shown in the preview only, over the hidden Apply): - and + step 25 levels, hold to repeat
	parts.levelBox = g_ui.createWidget("UIWidget", bar)
	parts.levelBox:setPhantom(true)
	parts.levelBox:setSize({ width = mobile and 170 or 132, height = h })
	parts.levelBox:addAnchor(AnchorRight, "parent", AnchorRight)
	parts.levelBox:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
	parts.levelMinus = g_ui.createWidget("LunarisDarkButton", parts.levelBox)
	parts.levelMinus:setId("previewLevelMinus")
	parts.levelMinus:setText("-")
	parts.levelMinus:setSize({ width = h, height = h })
	parts.levelMinus:addAnchor(AnchorLeft, "parent", AnchorLeft)
	parts.levelMinus:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
	parts.levelPlus = g_ui.createWidget("LunarisDarkButton", parts.levelBox)
	parts.levelPlus:setId("previewLevelPlus")
	parts.levelPlus:setText("+")
	parts.levelPlus:setSize({ width = h, height = h })
	parts.levelPlus:addAnchor(AnchorRight, "parent", AnchorRight)
	parts.levelPlus:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
	parts.levelValue = g_ui.createWidget("WheelCardTitle", parts.levelBox)
	parts.levelValue:setId("previewLevel")
	parts.levelValue:addAnchor(AnchorHorizontalCenter, "parent", AnchorHorizontalCenter)
	parts.levelValue:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
	if not mobile then
		parts.levelBox:setTooltip(tr("The level the preview plans for"))
	end
	parts.levelBox:setVisible(false)
	WheelUI.onHold(parts.levelMinus, function()
		actions.previewLevel(-25)
	end)
	WheelUI.onHold(parts.levelPlus, function()
		actions.previewLevel(25)
	end)
	WheelUI.onTap(parts.applyButton, function()
		actions.apply()
	end)
	WheelUI.onTap(parts.resetButton, function()
		actions.reset()
	end)
	WheelUI.onTap(parts.undoButton, function()
		actions.undo()
	end)
end

-- ------------------------------------------------------------------------------------------- phone: one panel at a time
local SIDE = { { "slicePanel", "Slice" }, { "summaryPanel", "Summary" }, { "pointsPanel", "Points" }, { "searchPanel", "Search" } }

function V.showSide(id)
	if not parts.sideTabs then
		return
	end
	for _, entry in ipairs(SIDE) do
		local panel = parts[entry[1]]
		if panel then
			panel:setVisible(entry[1] == id)
		end
	end
	WheelUI.setChip(parts.sideChips, id)
	state.side = id
end

-- ------------------------------------------------------------------------------------------- input on the wheel
local function onSelect(target)
	if target.kind == "slot" then
		state.selected = target.id
		state.selectedDomain = nil
		local s = state.draft
		state.pathPreview = nil
		if state.mode ~= "readonly" and not WheelModel.isOpen(s, target.id) then
			state.pathPreview = WheelModel.pathTo(s, target.id)
		end
		if parts.sideTabs then
			V.showSide("slicePanel")
		end
		V.refresh()
	elseif target.kind == "socket" then
		actions.openAtelier(target.domain)
	elseif target.kind == "medallion" or target.kind == "hub" then
		if parts.sideTabs then
			V.showSide("summaryPanel")
		end
	end
end

local function onAlternate(target)
	if target.kind ~= "slot" or state.mode == "readonly" then
		return
	end
	local id = target.id
	state.selected = id
	local mods = g_keyboard.isCtrlPressed() or g_keyboard.isShiftPressed() or g_keyboard.isAltPressed()
	if mods then
		local amount = stepAmount()
		if V.canAdd(id) > 0 then
			actions.change(id, amount)
		else
			actions.change(id, -amount)
		end
	elseif V.canAdd(id) > 0 then
		actions.change(id, math.huge)
	elseif V.canTake(id) > 0 then
		actions.change(id, -math.huge)
	else
		V.refresh()
	end
end

local function hoverCard(id, pos)
	local s = state.draft
	local slot = D().slots[id]
	local p = V.perk(id)
	local lines = {
		{ p.name, "#f2e2b4", "WheelCardTitle" },
		{ WheelTexts.DOMAINS[slot.domain].name .. " - " .. WheelTexts.number(s.slots[id]) .. " of " .. WheelTexts.number(slot.max) .. " points", QUIET },
		{ "Each point: " .. perPointText(id) },
	}
	for _, line in ipairs(statusLines(id)) do
		lines[#lines + 1] = line
	end
	WheelUI.showCard(lines, pos)
end

local function onHover(target, pos)
	local id = target and target.kind == "slot" and target.id or nil
	if state.hover ~= id then
		state.hover = id
		V.drawCanvas()
	end
	if id and not state.mobile then
		hoverCard(id, pos)
	else
		WheelUI.hideCard()
	end
end

local function onScroll(target, up)
	if state.mode == "readonly" then
		return
	end
	state.selected = target.id
	actions.change(target.id, up and stepAmount() or -stepAmount())
end

-- ------------------------------------------------------------------------------------------- building and drawing
-- panel: the tab's panel (WheelTabPanel); st: the window's state; acts: its actions
function V.build(panel, st, acts)
	state, actions = st, acts
	parts = {}
	for _, id in ipairs({ "slicePanel", "pointsPanel", "searchPanel", "summaryPanel", "bottomBar", "canvasHolder", "sideTabs" }) do
		parts[id] = panel:recursiveGetChildById(id)
	end
	buildSliceCard(parts.slicePanel)
	buildSearchCard(parts.searchPanel)
	buildSummaryCard(parts.summaryPanel)
	buildBar(parts.bottomBar)
	if parts.sideTabs then
		local choices = {}
		for _, entry in ipairs(SIDE) do
			choices[#choices + 1] = { entry[1], tr(entry[2]) }
		end
		parts.sideChips = WheelUI.chips(parts.sideTabs, choices, "slicePanel", V.showSide, 40)
		parts.sideChips:fill("parent")
		V.showSide(state.side or "slicePanel")
	end
	V.buildCanvas()
end

function V.buildCanvas()
	if canvas then
		canvas:destroy()
	end
	canvas = WheelCanvas.new(parts.canvasHolder, state.size, state.look, state.colourBlind)
	canvas:on({ onSelect = onSelect, onAlternate = onAlternate, onHover = onHover, onScroll = onScroll, onHoverMove = function(_, pos)
		if not state.mobile then
			WheelUI.moveCard(pos)
		end
	end })
end

function V.destroy()
	WheelUI.hideCard()
	if parts and parts.searchEvent then
		removeEvent(parts.searchEvent)
	end
	if canvas then
		canvas:destroy()
		canvas = nil
	end
	parts = nil
end

function V.isBuilt()
	return parts ~= nil
end

function V.refresh()
	if not parts then
		return
	end
	V.drawCanvas()
	V.drawSlice()
	V.drawPoints()
	V.drawSummary()
	V.drawBar()
	V.drawSearch(state.searchCounts)
end

function V.setSearchText(text)
	if parts and parts.searchField and parts.searchField:getText() ~= text then
		parts.searchField:setText(text)
	end
end
