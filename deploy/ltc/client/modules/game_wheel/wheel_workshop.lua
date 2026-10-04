-- Lunaris Client: the Fragment Workshop tab (wheel chat, D52): the vocation's 46 basic and 23 supreme mods with their
-- grades (shown I-IV; the server counts 0-3), how many of the player's gems carry each and how many sit in vessels,
-- the value now and at the next grade, the cost against the fragments and gold owned, and the upgrade (asked first).
-- Only mod ids that came in the server's own grade lists are ever sent (security bug 1 in WHEEL-RESEARCH 2.10; the
-- server checks them too since deploy/canary/fixes/a01-workshop-mod-id.diff). Upgrades need a protection zone (D55).

WheelWorkshop = {}
local W = WheelWorkshop

local state, actions, parts
local GOOD, WARN, BAD, QUIET = "#8fe0a0", "#f0d68a", "#f5965a", "#9aa3c0"

local function D()
	return WheelModel.data()
end

-- the width of a side card's lines (on a phone the cards scroll, their bar beside the lines; beside the smallest wheel
-- the side column is narrower here: wheel.lua layout's tab sizes)
local function lineWidth()
	local m = state.metrics
	return state.mobile and (m.tabListInner or m.listInner) or (m.tabCardInner or m.cardInner)
end

local function balance(kind)
	if state.mode == "preview" or state.demo then
		return (state.demo and state.demo[kind]) or 0
	end
	local p = g_game.getLocalPlayer()
	return p and p:getResourceBalance(ResourceTypes[kind]) or 0
end

-- the mods to list: the ids in the server's grade lists (or the data's for the vocation, in the preview)
function W.mods()
	local list = {}
	local w = state.server
	local basic = w.basicOrder
	local supreme = w.supremeOrder
	if not basic or #basic == 0 then
		basic = D().mods.basicOrder
	end
	if not supreme or #supreme == 0 then
		supreme = D().mods.supremeOrder[state.draft.vocation] or {}
	end
	for _, id in ipairs(basic) do
		list[#list + 1] = { id = id, supreme = false, grade = (w.basicGrades or {})[id] or 0, sent = w.basicGrades and w.basicGrades[id] ~= nil }
	end
	for _, id in ipairs(supreme) do
		list[#list + 1] = { id = id, supreme = true, grade = (w.supremeGrades or {})[id] or 0, sent = w.supremeGrades and w.supremeGrades[id] ~= nil }
	end
	return list
end

-- how many of the player's gems carry a mod, and how many of those sit in a vessel (the draft's)
function W.carriers(mod)
	local n, inVessel = 0, 0
	for _, gem in ipairs(state.server.gems or {}) do
		for i, id in ipairs(gem.mods) do
			if id == mod.id and (i == 3) == mod.supreme then
				n = n + 1
				if state.draft.vessels[gem.domain] == gem.index then
					inVessel = inVessel + 1
				end
			end
		end
	end
	return n, inVessel
end

-- on how many of the player's gems a mod would work below a grade (0-3): on a gem a mod works at most at the grade of
-- the mod before it (c05-grade-cap.diff; WheelModel.gemGrades)
function W.cappedOn(mod, grade)
	local n = 0
	for _, gem in ipairs(state.server.gems or {}) do
		local grades
		for i, id in ipairs(gem.mods or {}) do
			if id == mod.id and (i == 3) == mod.supreme then
				grades = grades or WheelModel.gemGrades(gem, state.server.basicGrades, state.server.supremeGrades)
				local cap = i > 1 and grades[i - 1].works or 3
				if cap < grade then
					n = n + 1
				end
			end
		end
	end
	return n
end

local function matches(mod)
	local f = state.modFilter
	if f.kind == "basic" and mod.supreme then
		return false
	end
	if f.kind == "supreme" and not mod.supreme then
		return false
	end
	if f.grade ~= nil and mod.grade ~= f.grade then
		return false
	end
	if f.vessel then
		local _, inVessel = W.carriers(mod)
		if inVessel == 0 then
			return false
		end
	end
	local text = state.search or ""
	if text ~= "" and not WheelView.modName(mod.id, mod.supreme):lower():find(text, 1, true) then
		return false
	end
	return true
end

function W.searchCount(text)
	if (text or "") == "" then
		return 0
	end
	local n = 0
	for _, mod in ipairs(W.mods()) do
		if WheelView.modName(mod.id, mod.supreme):lower():find(text, 1, true) then
			n = n + 1
		end
	end
	return n
end

local function costOf(mod)
	local list = mod.supreme and D().mods.upgrade.supreme or D().mods.upgrade.basic
	return list[mod.grade + 1]
end

-- why an upgrade cannot be done now (nil when it can)
local function blocker(mod)
	if state.mode ~= "live" then
		return state.mode == "preview" and tr("Not in the preview.") or tr("Only the wheel's owner can do this.")
	end
	local place = WheelAtelier.placeBlocker()
	if place then
		return place
	end
	if actions and actions.gemBusy and actions.gemBusy() then
		return tr("Waiting for the server.")
	end
	if mod.grade >= 3 then
		return tr("Grade IV: the highest.")
	end
	if not mod.sent then
		return tr("The server did not list this mod for you.")
	end
	local cost = costOf(mod)
	local fragments = balance(mod.supreme and "GREATER_FRAGMENT" or "LESSER_FRAGMENT")
	if fragments < cost.fragments then
		return "You have " .. fragments .. " of " .. cost.fragments .. " " .. (mod.supreme and "greater" or "lesser") .. " fragments."
	end
	if WheelAtelier.gold() < cost.gold then
		return "You have " .. WheelTexts.number(WheelAtelier.gold()) .. " of " .. WheelTexts.number(cost.gold) .. " gold."
	end
	return nil
end
W.blocker = blocker

-- ------------------------------------------------------------------------------------------- drawing
local function setPips(row, grade)
	row.pips:destroyChildren()
	for i = 0, 3 do
		local pip = g_ui.createWidget("WheelPip", row.pips)
		pip:addAnchor(AnchorLeft, "parent", AnchorLeft)
		pip:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
		pip:setMarginLeft(i * 15)
		if i <= grade then
			pip:setBackgroundColor("#f0d68a")
			pip:setBorderColor("#f0d68a")
		end
	end
end

local function drawList()
	local list = {}
	for _, mod in ipairs(W.mods()) do
		if matches(mod) then
			list[#list + 1] = mod
		end
	end
	local perPage = #parts.rows
	local pages = math.max(1, math.ceil(#list / perPage))
	state.modPage = math.max(1, math.min(state.modPage or 1, pages))
	local first = (state.modPage - 1) * perPage
	for i, row in ipairs(parts.rows) do
		local mod = list[first + i]
		row:setVisible(mod ~= nil)
		if mod then
			row.modRef = mod
			local effects = WheelTexts.shownEffects(WheelView.modEffects(mod.id, mod.supreme, mod.grade))
			local icon = WheelTexts.effectIcon(effects[1])
			if WheelCip.available() then
				local file, cut = WheelCip.mod(mod.id, mod.supreme)
				WheelCip.show(row.icon, file, cut, 30)
			elseif icon then
				WheelCanvas.setIcon(row.icon, icon, 26)
				row.icon:setSize({ width = 26, height = 26 })
			else
				row.icon:setVisible(false)
			end
			row.name:setText(WheelView.modName(mod.id, mod.supreme))
			local n, inVessel = W.carriers(mod)
			local carriers = n == 0 and tr("on none of your gems") or (n .. (n == 1 and " gem" or " gems") .. (inVessel > 0 and (", " .. inVessel .. " in a vessel") or ""))
			row.info:setText((mod.supreme and "Supreme - " or "Basic - ") .. carriers)
			row.grade:setText(WheelTexts.GRADES[mod.grade + 1])
			setPips(row, mod.grade)
			row:setChecked(state.selectedMod and state.selectedMod.id == mod.id and state.selectedMod.supreme == mod.supreme)
		end
	end
	parts.pageLabel:setText(#list == 0 and tr("No mod matches.") or ("Page " .. state.modPage .. " of " .. pages .. " (" .. #list .. " mods)"))
	parts.prevPage:setEnabled(state.modPage > 1)
	parts.nextPage:setEnabled(state.modPage < pages)
end

local function drawFilters()
	local card = parts.filterList or parts.filterPanel
	if not card.built then
		card.built = true
		local h = state.mobile and 40 or 24
		WheelUI.title(card, tr("Fragments"))
		card.lesser = WheelUI.pair(card, tr("Lesser Fragments"), "0")
		card.greater = WheelUI.pair(card, tr("Greater Fragments"), "0")
		card.gold = WheelUI.pair(card, tr("Gold"), "0")
		WheelUI.lines(card, tr("Fragments count from your backpack and your stash, gold from your bank and your backpack."), "WheelNoteLine", nil, lineWidth())
		WheelUI.gap(card, 6)
		WheelUI.title(card, tr("Show"))
		WheelUI.chips(card, { { "all", tr("All") }, { "basic", tr("Basic") }, { "supreme", tr("Supreme") } }, "all", function(id)
			state.modFilter.kind = id ~= "all" and id or nil
			state.modPage = 1
			W.refresh()
		end, h)
		WheelUI.chips(card, { { "any", tr("Any") }, { 0, "I" }, { 1, "II" }, { 2, "III" }, { 3, "IV" } }, "any", function(id)
			state.modFilter.grade = id ~= "any" and id or nil
			state.modPage = 1
			W.refresh()
		end, h)
		card.vesselChip = WheelUI.chips(card, { { "vessel", tr("In a Vessel") } }, nil, function()
			state.modFilter.vessel = not state.modFilter.vessel
			WheelUI.setChip(card.vesselChip, state.modFilter.vessel and "vessel" or nil)
			state.modPage = 1
			W.refresh()
		end, h)
		WheelUI.gap(card, 6)
		WheelUI.lines(card, tr("A grade counts for every gem with that mod. Each mod at grade IV adds one wheel point."), "WheelNoteLine", nil, lineWidth())
	end
	card.lesser.value:setText(WheelTexts.number(balance("LESSER_FRAGMENT")))
	card.greater.value:setText(WheelTexts.number(balance("GREATER_FRAGMENT")))
	card.gold.value:setText(WheelTexts.number(WheelAtelier.gold()))
end

local function drawMod()
	local card = parts.modList or parts.modPanel
	card:destroyChildren()
	local inner = lineWidth()
	local mod = state.selectedMod
	if mod then
		-- the grade may have changed since it was picked
		for _, m in ipairs(W.mods()) do
			if m.id == mod.id and m.supreme == mod.supreme then
				mod = m
			end
		end
		state.selectedMod = mod
	end
	-- (another mod: its card from the top)
	local shown = mod and ((mod.supreme and "s" or "b") .. mod.id) or nil
	if parts.modBar and parts.modShown ~= shown then
		parts.modBar:setValue(0)
	end
	parts.modShown = shown
	if not mod then
		WheelUI.title(card, tr("Pick a Mod"))
		WheelUI.lines(card, tr("Click a mod to see its grades, what the next one gives and what it costs."), "WheelNoteLine", nil, inner)
		return
	end
	local effects = WheelTexts.shownEffects(WheelView.modEffects(mod.id, mod.supreme, mod.grade))
	WheelUI.lines(card, WheelView.modName(mod.id, mod.supreme), "WheelCardTitle", nil, inner)
	WheelUI.lines(card, (mod.supreme and "Supreme mod" or "Basic mod") .. " - Grade " .. WheelTexts.GRADES[mod.grade + 1] .. " of IV", "WheelNoteLine", nil, inner)
	WheelUI.gap(card, 4)
	WheelUI.lines(card, tr("Now:"), "WheelLine", "#f2e2b4", inner)
	for _, e in ipairs(effects) do
		WheelUI.lines(card, "   " .. WheelTexts.modEffectText(e), "WheelLine", WheelTexts.isWeakness(e) and WARN or nil, inner)
	end
	if mod.grade < 3 then
		WheelUI.lines(card, "At Grade " .. WheelTexts.GRADES[mod.grade + 2] .. ":", "WheelLine", "#f2e2b4", inner)
		for _, e in ipairs(WheelTexts.shownEffects(WheelView.modEffects(mod.id, mod.supreme, mod.grade + 1))) do
			-- (a weakness is no gain: never in the gain's green)
			WheelUI.lines(card, "   " .. WheelTexts.modEffectText(e), "WheelLine", WheelTexts.isWeakness(e) and WARN or GOOD, inner)
		end
		if mod.grade + 1 == 3 then
			WheelUI.lines(card, "   +1 wheel point", "WheelLine", GOOD, inner)
		end
		local cost = costOf(mod)
		WheelUI.gap(card, 4)
		WheelUI.lines(card, "Costs " .. cost.fragments .. " " .. (mod.supreme and "greater" or "lesser") .. " fragments and " .. WheelTexts.number(cost.gold) .. " gold.", "WheelLine", nil, inner)
	end
	local n, inVessel = W.carriers(mod)
	WheelUI.lines(card, "On " .. n .. " of your gems" .. (n > 0 and (", " .. inVessel .. " in a vessel") or "") .. ".", "WheelNoteLine", nil, inner)
	-- the gems where the mod before it holds it lower (at the grade the card is about: the next one, or IV)
	local grade = math.min(mod.grade + 1, 3)
	local capped = W.cappedOn(mod, grade)
	if capped > 0 then
		local text = mod.grade < 3 and ("At Grade " .. WheelTexts.GRADES[grade + 1] .. " it is capped on " .. capped .. " of them by the mod before it.") or ("Capped on " .. capped .. " of them by the mod before it.")
		WheelUI.lines(card, text, "WheelNoteLine", WARN, inner)
	end
	WheelUI.gap(card, 4)
	if mod.grade < 3 then
		local why = blocker(mod)
		local b = g_ui.createWidget("LunarisGoldButton", card)
		b:setText("Upgrade to Grade " .. WheelTexts.GRADES[mod.grade + 2])
		b:setHeight(state.mobile and 44 or 28)
		b:setEnabled(why == nil)
		WheelUI.onTap(b, function()
			actions.upgrade(mod)
		end)
		if why then
			WheelUI.lines(card, why, "WheelNoteLine", BAD, inner)
		end
	end
	WheelUI.gap(card, 6)
	-- (c05-grade-cap.diff: the server caps a mod at the grade of the mod before it on each gem)
	WheelUI.lines(card, tr("On a gem, a mod works at most at the grade of the mod before it."), "WheelNoteLine", QUIET, inner)
end

-- ------------------------------------------------------------------------------------------- building
local SIDE = { { "modPanel", "Mod" }, { "filterPanel", "Filters" } }

function W.showSide(id)
	if not parts.sideChips then
		return
	end
	for _, entry in ipairs(SIDE) do
		parts[entry[1]]:setVisible(entry[1] == id)
	end
	WheelUI.setChip(parts.sideChips, id)
end

local function buildCentre(centre)
	local mobile = state.mobile
	local rowHeight = mobile and 48 or 40
	local pagerHeight = mobile and 44 or 26
	local count = math.max(4, math.floor((state.metrics.tabHeight - pagerHeight - 6) / (rowHeight + 4)))
	parts.rows = {}
	for i = 1, count do
		local row = g_ui.createWidget("WheelModRow", centre)
		row:setHeight(rowHeight)
		row:addAnchor(AnchorTop, "parent", AnchorTop)
		row:addAnchor(AnchorLeft, "parent", AnchorLeft)
		row:addAnchor(AnchorRight, "parent", AnchorRight)
		row:setMarginTop((i - 1) * (rowHeight + 4))
		WheelUI.onTap(row, function()
			if row.modRef then
				state.selectedMod = row.modRef
				if parts.sideChips then
					W.showSide("modPanel")
				end
				W.refresh()
			end
		end)
		parts.rows[i] = row
	end
	local pager = g_ui.createWidget("UIWidget", centre)
	pager:setPhantom(true)
	pager:setHeight(pagerHeight)
	pager:addAnchor(AnchorLeft, "parent", AnchorLeft)
	pager:addAnchor(AnchorRight, "parent", AnchorRight)
	pager:addAnchor(AnchorBottom, "parent", AnchorBottom)
	parts.prevPage = g_ui.createWidget("LunarisDarkButton", pager)
	parts.prevPage:setText("<")
	parts.prevPage:setSize({ width = mobile and 60 or 40, height = pagerHeight })
	parts.prevPage:addAnchor(AnchorLeft, "parent", AnchorLeft)
	parts.prevPage:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
	parts.nextPage = g_ui.createWidget("LunarisDarkButton", pager)
	parts.nextPage:setText(">")
	parts.nextPage:setSize({ width = mobile and 60 or 40, height = pagerHeight })
	parts.nextPage:addAnchor(AnchorRight, "parent", AnchorRight)
	parts.nextPage:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
	parts.pageLabel = g_ui.createWidget("WheelLine", pager)
	parts.pageLabel:addAnchor(AnchorHorizontalCenter, "parent", AnchorHorizontalCenter)
	parts.pageLabel:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
	WheelUI.onTap(parts.prevPage, function()
		state.modPage = state.modPage - 1
		W.refresh()
	end)
	WheelUI.onTap(parts.nextPage, function()
		state.modPage = state.modPage + 1
		W.refresh()
	end)
end

function W.build(panel, st, acts)
	state, actions = st, acts
	parts = {}
	for _, id in ipairs({ "filterPanel", "modPanel", "centre", "sideTabs" }) do
		parts[id] = panel:recursiveGetChildById(id)
	end
	state.modFilter = state.modFilter or {}
	buildCentre(parts.centre)
	if state.mobile then
		-- (on a phone the side cards scroll by finger: beside the smallest wheel the Upgrade button and the last lines ran
		-- past the card's bottom; wheel.mobile.otui gives these cards no layout of their own)
		parts.modList, parts.modBar = WheelUI.scrollList(parts.modPanel, 0)
		parts.modList:getLayout():setSpacing(4)
		parts.filterList = WheelUI.scrollList(parts.filterPanel, 0)
		parts.filterList:getLayout():setSpacing(4)
	end
	if parts.sideTabs then
		local choices = {}
		for _, entry in ipairs(SIDE) do
			choices[#choices + 1] = { entry[1], tr(entry[2]) }
		end
		parts.sideChips = WheelUI.chips(parts.sideTabs, choices, "modPanel", W.showSide, 40)
		parts.sideChips:fill("parent")
		W.showSide("modPanel")
	end
end

-- the window's state and actions, before the tab is built (the search counts use them)
function W.attach(st, acts)
	state, actions = st, acts
end

function W.isBuilt()
	return parts ~= nil
end

function W.destroy()
	parts = nil
end

function W.refresh()
	if not parts then
		return
	end
	drawFilters()
	drawList()
	drawMod()
end
