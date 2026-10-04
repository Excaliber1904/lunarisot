-- Lunaris Client: the Gem Atelier tab (wheel chat, D52): the gems still to reveal (carried only), gold, the four
-- vessels, the revealed gems as cards with filters and pages, and the chosen gem's mods and actions. Every action is
-- checked here first and the reason shown on the button's line (the server checks the same and says why it refuses:
-- deploy/canary/fixes/a07-atelier-checks.diff); only dismantling asks first.
--
-- Rules shown up front (as the Standard Client): a gem fits only its own domain's vessel and is saved with Apply (the
-- vessels travel in the save); gem actions need a protection zone (D55, a04-place-rule.diff); Switch Domain and
-- Dismantle need the gem unlocked, out of its vessel and not the last gem of its domain; at most 600 revealed gems.
-- A mod on a gem works at most at the grade of the mods before it (c05-grade-cap.diff): the window says so.

WheelAtelier = {}
local A = WheelAtelier

local state, actions, parts
local GOOD, WARN, BAD, QUIET = "#8fe0a0", "#f0d68a", "#f5965a", "#9aa3c0"
local PAGE = 9

local function D()
	return WheelModel.data()
end

-- the width of a side card's lines (on a phone the cards scroll, their bar beside the lines; beside the smallest wheel
-- the side column is narrower here: wheel.lua layout's tab sizes)
local function lineWidth()
	local m = state.metrics
	return state.mobile and (m.tabListInner or m.listInner) or (m.tabCardInner or m.cardInner)
end

-- the centre's width (the wheel's size, wider beside the smallest wheel on a phone)
local function centreWidth()
	return state.metrics.tabCentre or state.metrics.centre
end

-- a gem action on its way to the server: the buttons wait for its answer (a second click paid twice)
local function busy()
	return actions ~= nil and actions.gemBusy ~= nil and actions.gemBusy()
end

-- the most revealed gems a character keeps (the server's MAX_REVEALED_GEMS)
local function gemLimit()
	return D().gems.limit or 600
end

local function colour(domain)
	local palette = state.colourBlind and WheelCanvas.COLOUR_BLIND or WheelCanvas.LOOKS[state.look].colours
	return palette[domain]
end

local function qualityName(q)
	return WheelTexts.QUALITIES[q] .. " Gem"
end

-- the server's numbers that live outside the wheel message: carried gems, gold, fragments (0xEE balances)
local function balance(kind)
	if state.mode == "preview" or state.demo then
		return (state.demo and state.demo[kind]) or 0
	end
	local p = g_game.getLocalPlayer()
	return p and p:getResourceBalance(ResourceTypes[kind]) or 0
end

function A.gold()
	return balance("BANK_BALANCE") + balance("GOLD_EQUIPPED")
end

local function carried(quality)
	return balance(({ [0] = "LESSER_GEMS", "REGULAR_GEMS", "GREATER_GEMS" })[quality])
end

local function gems()
	return state.server.gems or {}
end

-- where a gem sits in the draft (its domain's vessel), or nil
local function vesselOf(gem)
	if state.draft.vessels[gem.domain] == gem.index then
		return gem.domain
	end
	return nil
end

local function savedInVessel(gem)
	return state.base.vessels[gem.domain] == gem.index
end

local function domainCount(domain)
	local n = 0
	for _, g in ipairs(gems()) do
		if g.domain == domain then
			n = n + 1
		end
	end
	return n
end

-- gem actions and upgrades need a protection zone (the server's options byte; D55)
function A.placeBlocker()
	if state.mode == "live" and not state.canTakeOut then
		return tr("Only in a protection zone: a temple, a depot, a house or a boat.")
	end
	return nil
end

-- why a gem action cannot be done now (nil when it can)
local function blocker(gem, action)
	if state.mode ~= "live" then
		return state.mode == "preview" and tr("Not in the preview.") or tr("Only the wheel's owner can do this.")
	end
	local place = A.placeBlocker()
	if place then
		return place
	end
	if busy() then
		return tr("Waiting for the server.")
	end
	if action == "rotate" or action == "dismantle" then
		if gem.locked then
			return tr("It is locked: unlock it first.")
		end
		if vesselOf(gem) or savedInVessel(gem) then
			return tr("It sits in its vessel: take it out and press Apply first.")
		end
		if domainCount(gem.domain) <= 1 then
			return tr("It is the last gem of its domain.")
		end
		if action == "rotate" and A.gold() < D().gems.rotate[gem.quality + 1] then
			return "Not enough gold: it costs " .. WheelTexts.number(D().gems.rotate[gem.quality + 1]) .. "."
		end
	end
	return nil
end

-- ------------------------------------------------------------------------------------------- the mods on a gem
-- each mod of a gem: its effects at the grade it works at on this gem (its own, capped by the mods before it:
-- WheelModel.gemGrades), its own grade, and whether it works now (the gem in its vessel, the vessel's resonance high
-- enough: Dormant 1 mod, Awakened 2, Radiant 3)
function A.gemMods(gem)
	local resonance = WheelModel.conviction(state.draft).resonance[gem.domain] or 0
	local inVessel = vesselOf(gem) ~= nil
	local grades = WheelModel.gemGrades(gem, state.server.basicGrades, state.server.supremeGrades)
	local out = {}
	for i, modId in ipairs(gem.mods) do
		local supreme = i == 3
		local g = grades[i]
		local effects = WheelTexts.shownEffects(WheelView.modEffects(modId, supreme, g.works))
		out[#out + 1] = { id = modId, supreme = supreme, grade = g.works, own = g.own, capped = g.capped, effects = effects, on = inVessel and i <= resonance, need = i }
	end
	return out
end

local function setMark(widget, on)
	WheelCanvas.setIcon(widget, { glyph = on and "check" or "cross" }, 16)
	widget:setSize({ width = 12, height = 12 })
end

-- ------------------------------------------------------------------------------------------- filters and the list
local function matches(gem)
	local f = state.gemFilter
	if f.domain ~= nil and gem.domain ~= f.domain then
		return false
	end
	if f.quality ~= nil and gem.quality ~= f.quality then
		return false
	end
	if f.locked and not gem.locked then
		return false
	end
	local text = state.search or ""
	if text ~= "" then
		local words = {}
		for _, m in ipairs(A.gemMods(gem)) do
			for _, e in ipairs(m.effects) do
				words[#words + 1] = WheelTexts.modEffectText(e)
			end
		end
		if not table.concat(words, " "):lower():find(text, 1, true) then
			return false
		end
	end
	return true
end

function A.filtered()
	local list = {}
	for _, gem in ipairs(gems()) do
		if matches(gem) then
			list[#list + 1] = gem
		end
	end
	return list
end

-- how many gems match the search (for the search line on the wheel tab)
function A.searchCount(text)
	if (text or "") == "" then
		return 0
	end
	local n = 0
	for _, gem in ipairs(gems()) do
		for _, m in ipairs(A.gemMods(gem)) do
			local found = false
			for _, e in ipairs(m.effects) do
				if WheelTexts.modEffectText(e):lower():find(text, 1, true) then
					found = true
				end
			end
			if found then
				n = n + 1
				break
			end
		end
	end
	return n
end

-- ------------------------------------------------------------------------------------------- the reveal card
local function drawReveal()
	local card = parts.revealList or parts.revealPanel
	card:destroyChildren()
	local inner = lineWidth()
	WheelUI.title(card, tr("Reveal Gems"))
	local voc = state.draft.vocation
	-- why no gem can be revealed now, for all three (written on the card: a phone shows no tooltips, and a PC none on an
	-- off button)
	local shared
	if state.mode ~= "live" then
		shared = state.mode == "preview" and tr("Not in the preview.") or tr("Only the wheel's owner can do this.")
	elseif A.placeBlocker() then
		shared = A.placeBlocker()
	elseif busy() then
		shared = tr("Waiting for the server.")
	elseif #gems() >= gemLimit() then
		shared = WheelTexts.number(gemLimit()) .. " revealed gems are the most you can keep. Dismantle some first."
	end
	for q = 0, 2 do
		local row = g_ui.createWidget("UIWidget", card)
		row:setPhantom(true)
		row:setHeight(state.mobile and 48 or 40)
		local item = g_ui.createWidget("UIItem", row)
		item:setVirtual(true)
		item:setPhantom(true)
		item:setSize({ width = 32, height = 32 })
		item:addAnchor(AnchorLeft, "parent", AnchorLeft)
		item:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
		local ids = (D().gems.items or {})[voc]
		if ids and ids[q + 1] then
			item:setItemId(ids[q + 1])
		end
		local name = g_ui.createWidget("WheelLine", row)
		name:setText(WheelTexts.QUALITIES[q] .. " Gems: " .. carried(q))
		name:addAnchor(AnchorLeft, "parent", AnchorLeft)
		name:addAnchor(AnchorTop, "parent", AnchorTop)
		name:setMarginLeft(38)
		name:setMarginTop(state.mobile and 8 or 4)
		local cost = g_ui.createWidget("WheelNoteLine", row)
		cost:setText(WheelTexts.number(D().gems.reveal[q + 1]) .. " gold")
		cost:addAnchor(AnchorLeft, "parent", AnchorLeft)
		cost:addAnchor(AnchorTop, "parent", AnchorTop)
		cost:setMarginLeft(38)
		cost:setMarginTop(state.mobile and 26 or 21)
		local button = g_ui.createWidget("LunarisGoldButton", row)
		button:setText(tr("Reveal"))
		button:setSize({ width = state.mobile and 96 or 70, height = state.mobile and 40 or 26 })
		button:addAnchor(AnchorRight, "parent", AnchorRight)
		button:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
		-- this size's own reason, under its row
		local why = shared
		if not why then
			if carried(q) <= 0 then
				why = "You carry no " .. WheelTexts.QUALITIES[q]:lower() .. " gem."
			elseif A.gold() < D().gems.reveal[q + 1] then
				why = tr("Not enough gold (bank and carried).")
			end
			if why then
				WheelUI.lines(card, why, "WheelNoteLine", BAD, inner)
			end
		end
		button:setEnabled(why == nil)
		if not state.mobile then
			button:setTooltip(why or "")
		end
		WheelUI.onTap(button, function()
			actions.reveal(q)
		end)
	end
	if shared then
		WheelUI.lines(card, shared, "WheelNoteLine", BAD, inner)
	end
	WheelUI.rule(card)
	WheelUI.pair(card, tr("Gold in the Bank"), WheelTexts.number(balance("BANK_BALANCE")))
	WheelUI.pair(card, tr("Gold Carried"), WheelTexts.number(balance("GOLD_EQUIPPED")))
	WheelUI.rule(card)
	local count = #gems()
	local near = count >= gemLimit() - 10
	WheelUI.pair(card, tr("Revealed Gems"), WheelTexts.number(count) .. " of " .. WheelTexts.number(gemLimit()), near and BAD or nil)
	if near then
		WheelUI.lines(card, "You can keep " .. WheelTexts.number(gemLimit()) .. " revealed gems. Dismantle some before you reach it.", "WheelLine", BAD, inner)
	end
	WheelUI.lines(card, tr("Only gems you carry can be revealed: gems in your stash do not count."), "WheelNoteLine", nil, inner)
end

-- ------------------------------------------------------------------------------------------- the centre
local function drawVessels()
	local row = parts.vesselRow
	local conviction = WheelModel.conviction(state.draft)
	for domain = 0, 3 do
		local card = row.cards[domain]
		local resonance = conviction.resonance[domain] or 0
		card.name:setText(WheelTexts.DOMAINS[domain].name)
		WheelCanvas.setIcon(card.glyph, { glyph = WheelTexts.DOMAINS[domain].glyph }, 16)
		WheelCanvas.setDeco(card.socket, state.look, "socket")
		local index = state.draft.vessels[domain]
		local gem
		for _, g in ipairs(gems()) do
			if g.index == index then
				gem = g
			end
		end
		if gem then
			WheelCanvas.setGemFor(card.gem, gem, state.draft.vocation, colour(domain), 30)
		else
			card.gem:setVisible(false)
		end
		card.stage:setText(WheelTexts.VESSEL_STAGES[resonance] .. (gem and (" - " .. math.min(resonance, #gem.mods) .. "/" .. #gem.mods) or ""))
		card.stage:setColor(resonance > 0 and "#dfe4f6" or QUIET)
		card:setChecked(state.gemFilter.domain == domain)
		-- (no corelib tooltip on a phone: it never shows on touch; the card's stage line says how many mods work)
		if not state.mobile then
			card:setTooltip(gem and (qualityName(gem.quality) .. ": " .. math.min(resonance, #gem.mods) .. " of " .. #gem.mods .. " mods work") or tr("No gem in this vessel. Pick a gem of this domain and place it here."))
		end
	end
end

-- the cards that fit between the filters and the pager: three rows on the larger wheel, two on the smaller one and on
-- phones (a third row ran under the page buttons)
local function perPage()
	local height = parts.centre:getHeight()
	if height <= 0 then
		height = state.metrics.tabHeight or 0
	end
	local free = height - parts.cardsTop - parts.pagerHeight - 4
	return 3 * math.max(1, math.min(PAGE / 3, math.floor((free + 8) / 104)))
end

local function drawCards()
	local list = A.filtered()
	local onPage = perPage()
	local pages = math.max(1, math.ceil(#list / onPage))
	state.gemPage = math.max(1, math.min(state.gemPage or 1, pages))
	local first = (state.gemPage - 1) * onPage
	for i = 1, PAGE do
		local card = parts.gemCards[i]
		local gem = i <= onPage and list[first + i] or nil
		card:setVisible(gem ~= nil)
		if gem then
			card.gemRef = gem
			WheelCanvas.setGemFor(card.gem, gem, state.draft.vocation, colour(gem.domain), 44)
			card.title:setText(qualityName(gem.quality))
			card.domain:setText(WheelTexts.DOMAINS[gem.domain].name)
			card.lock:setVisible(gem.locked)
			if gem.locked then
				WheelCanvas.setIcon(card.lock, { glyph = "lock" }, 16)
			end
			card.vessel:setVisible(vesselOf(gem) ~= nil)
			if vesselOf(gem) then
				WheelCanvas.setIcon(card.vessel, { glyph = "vessel" }, 16)
			end
			card.mods:destroyChildren()
			for _, m in ipairs(A.gemMods(gem)) do
				local line = g_ui.createWidget("WheelModLine", card.mods)
				setMark(line.mark, m.on)
				local text = m.effects[1] and WheelTexts.modShort(m.effects[1]) or "?"
				local shown, cut = WheelUI.fit(text, card:getWidth() - 27, "WheelLine")
				line.text:setText(shown)
				-- (a cut line shows its whole text on hover; on a phone a tap picks the gem, whose card shows it all)
				local hover = cut and not state.mobile
				line:setTooltip(hover and (m.effects[1] and WheelTexts.modEffectText(m.effects[1]) or text) or "")
				line:setPhantom(not hover)
				line.text:setColor(m.on and "#dfe4f6" or QUIET)
			end
			card:setChecked(state.selectedGem == gem.index)
		end
	end
	parts.pageLabel:setText(#list == 0 and tr("No gem matches.") or ("Page " .. state.gemPage .. " of " .. pages .. " (" .. #list .. " gems)"))
	parts.prevPage:setEnabled(state.gemPage > 1)
	parts.nextPage:setEnabled(state.gemPage < pages)
end

-- ------------------------------------------------------------------------------------------- the chosen gem
local function drawGem()
	local card = parts.gemList or parts.gemPanel
	card:destroyChildren()
	local inner = lineWidth()
	local gem
	for _, g in ipairs(gems()) do
		if g.index == state.selectedGem then
			gem = g
		end
	end
	-- (another gem: its card from the top)
	if parts.gemBar and parts.gemShown ~= state.selectedGem then
		parts.gemBar:setValue(0)
	end
	parts.gemShown = state.selectedGem
	if not gem then
		WheelUI.title(card, tr("Pick a Gem"))
		WheelUI.lines(card, tr("Click a gem to see its mods and what you can do with it."), "WheelNoteLine", nil, inner)
		WheelUI.gap(card, 6)
		WheelUI.lines(card, tr("A gem works only in its own domain's vessel. Each full vessel slice of that domain switches on one more of its mods."), "WheelLine", nil, inner)
		return
	end
	local head = g_ui.createWidget("UIWidget", card)
	head:setPhantom(true)
	head:setHeight(70)
	local picture = g_ui.createWidget("UIWidget", head)
	picture:setPhantom(true)
	picture:setSize({ width = 64, height = 64 })
	picture:addAnchor(AnchorLeft, "parent", AnchorLeft)
	picture:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
	WheelCanvas.setGemFor(picture, gem, state.draft.vocation, colour(gem.domain), 64)
	local title = g_ui.createWidget("WheelCardTitle", head)
	title:setText(qualityName(gem.quality))
	title:addAnchor(AnchorLeft, "parent", AnchorLeft)
	title:addAnchor(AnchorTop, "parent", AnchorTop)
	title:setMarginLeft(72)
	title:setMarginTop(10)
	local where = g_ui.createWidget("WheelNoteLine", head)
	where:setText(WheelTexts.DOMAINS[gem.domain].name .. (gem.locked and " - Locked" or ""))
	where:addAnchor(AnchorLeft, "parent", AnchorLeft)
	where:addAnchor(AnchorTop, "parent", AnchorTop)
	where:setMarginLeft(72)
	where:setMarginTop(30)
	local vessel = g_ui.createWidget("WheelNoteLine", head)
	vessel:setText(vesselOf(gem) and tr("In its vessel") or tr("Not in a vessel"))
	vessel:setColor(vesselOf(gem) and GOOD or QUIET)
	vessel:addAnchor(AnchorLeft, "parent", AnchorLeft)
	vessel:addAnchor(AnchorTop, "parent", AnchorTop)
	vessel:setMarginLeft(72)
	vessel:setMarginTop(46)
	local resonance = WheelModel.conviction(state.draft).resonance[gem.domain] or 0
	for _, m in ipairs(A.gemMods(gem)) do
		local name = WheelView.modName(m.id, m.supreme)
		WheelUI.lines(card, (m.supreme and "Supreme: " or "Basic: ") .. name .. " (Grade " .. WheelTexts.GRADES[m.own + 1] .. ")", "WheelLine", "#f2e2b4", inner)
		if m.capped then
			WheelUI.lines(card, "   Works at Grade " .. WheelTexts.GRADES[m.grade + 1] .. " on this gem: a mod works at most at the grade of the mod before it.", "WheelNoteLine", nil, inner)
		end
		for _, e in ipairs(m.effects) do
			-- (a weakness is no gain: never in the gain's green)
			local colour = m.on and (WheelTexts.isWeakness(e) and WARN or GOOD) or QUIET
			WheelUI.lines(card, "   " .. WheelTexts.modEffectText(e), "WheelLine", colour, inner)
		end
		if not m.on then
			local why = vesselOf(gem) and ("Works at " .. WheelTexts.VESSEL_STAGES[m.need] .. ": fill " .. (m.need - resonance) .. " more vessel slice" .. ((m.need - resonance) > 1 and "s" or "") .. " in the " .. WheelTexts.DOMAINS[gem.domain].name .. ".") or tr("Works only in its vessel.")
			WheelUI.lines(card, "   " .. why, "WheelNoteLine", nil, inner)
		end
	end
	WheelUI.gap(card, 4)
	local function button(style, text, enabled, why, fn)
		local b = g_ui.createWidget(style, card)
		b:setText(text)
		b:setHeight(state.mobile and 42 or 26)
		b:setEnabled(enabled)
		WheelUI.onTap(b, fn)
		if why then
			WheelUI.lines(card, why, "WheelNoteLine", BAD, inner)
		end
		return b
	end
	local inV = vesselOf(gem) ~= nil
	local canSocket = state.mode ~= "readonly"
	button("LunarisGoldButton", inV and tr("Take Out of Vessel") or tr("Place in Vessel"), canSocket, nil, function()
		actions.socket(gem, not inV)
	end)
	local rot = blocker(gem, "rotate")
	button("LunarisDarkButton", "Switch Domain (" .. WheelTexts.number(D().gems.rotate[gem.quality + 1]) .. " gold)", rot == nil, rot, function()
		actions.gemAction("rotate", gem)
	end)
	local lockWhy = blocker(gem, "lock")
	button("LunarisDarkButton", gem.locked and tr("Unlock") or tr("Lock"), lockWhy == nil, lockWhy, function()
		actions.gemAction("lock", gem)
	end)
	local dis = blocker(gem, "dismantle")
	button("LunarisDarkButton", tr("Dismantle"), dis == nil, dis, function()
		actions.gemAction("dismantle", gem)
	end)
end

-- ------------------------------------------------------------------------------------------- building
local function buildCentre(centre)
	local mobile = state.mobile
	-- the vessels
	local row = g_ui.createWidget("UIWidget", centre)
	row:setPhantom(true)
	row:addAnchor(AnchorTop, "parent", AnchorTop)
	row:addAnchor(AnchorLeft, "parent", AnchorLeft)
	row:addAnchor(AnchorRight, "parent", AnchorRight)
	row:setHeight(96)
	row.cards = {}
	local width = math.floor((centreWidth() - 3 * 8) / 4)
	for domain = 0, 3 do
		local card = g_ui.createWidget("WheelVesselCard", row)
		card:setWidth(width)
		card:addAnchor(AnchorTop, "parent", AnchorTop)
		card:addAnchor(AnchorLeft, "parent", AnchorLeft)
		card:setMarginLeft(domain * (width + 8))
		WheelUI.onTap(card, function()
			state.gemFilter.domain = state.gemFilter.domain ~= domain and domain or nil
			WheelUI.setChip(parts.domainChips, state.gemFilter.domain or "all")
			state.gemPage = 1
			A.refresh()
		end)
		row.cards[domain] = card
	end
	parts.vesselRow = row
	-- the filters
	local h = mobile and 40 or 24
	local domainChoices = { { "all", tr("All") } }
	for domain = 0, 3 do
		domainChoices[#domainChoices + 1] = { domain, WheelTexts.DOMAINS[domain].name }
	end
	parts.domainChips = WheelUI.chips(centre, domainChoices, "all", function(id)
		state.gemFilter.domain = id ~= "all" and id or nil
		state.gemPage = 1
		A.refresh()
	end, h)
	parts.domainChips:addAnchor(AnchorTop, "parent", AnchorTop)
	parts.domainChips:addAnchor(AnchorLeft, "parent", AnchorLeft)
	parts.domainChips:addAnchor(AnchorRight, "parent", AnchorRight)
	parts.domainChips:setMarginTop(104)
	local qualityChoices = { { "all", tr("All") } }
	for q = 0, 2 do
		qualityChoices[#qualityChoices + 1] = { q, WheelTexts.QUALITIES[q] }
	end
	qualityChoices[#qualityChoices + 1] = { "locked", tr("Locked") }
	parts.qualityChips = WheelUI.chips(centre, qualityChoices, "all", function(id)
		if id == "locked" then
			state.gemFilter.locked = not state.gemFilter.locked
			state.gemFilter.quality = nil
		else
			state.gemFilter.locked = false
			state.gemFilter.quality = id ~= "all" and id or nil
		end
		state.gemPage = 1
		A.refresh()
	end, h)
	parts.qualityChips:addAnchor(AnchorTop, "parent", AnchorTop)
	parts.qualityChips:addAnchor(AnchorLeft, "parent", AnchorLeft)
	parts.qualityChips:addAnchor(AnchorRight, "parent", AnchorRight)
	parts.qualityChips:setMarginTop(104 + h + 6)
	-- the cards, three by three (as many rows as fit: perPage)
	local top = 104 + 2 * (h + 6) + 2
	parts.cardsTop, parts.pagerHeight = top, mobile and 44 or 26
	local cw = math.floor((centreWidth() - 2 * 8) / 3)
	parts.gemCards = {}
	for i = 1, PAGE do
		local card = g_ui.createWidget("WheelGemCard", centre)
		card:setWidth(cw)
		card:addAnchor(AnchorTop, "parent", AnchorTop)
		card:addAnchor(AnchorLeft, "parent", AnchorLeft)
		card:setMarginTop(top + math.floor((i - 1) / 3) * 104)
		card:setMarginLeft(((i - 1) % 3) * (cw + 8))
		WheelUI.onTap(card, function()
			if card.gemRef then
				state.selectedGem = card.gemRef.index
				if parts.sideChips then
					A.showSide("gemPanel")
				end
				A.refresh()
			end
		end)
		parts.gemCards[i] = card
	end
	-- the pages
	local pager = g_ui.createWidget("UIWidget", centre)
	pager:setPhantom(true)
	pager:setHeight(mobile and 44 or 26)
	pager:addAnchor(AnchorLeft, "parent", AnchorLeft)
	pager:addAnchor(AnchorRight, "parent", AnchorRight)
	pager:addAnchor(AnchorBottom, "parent", AnchorBottom)
	parts.prevPage = g_ui.createWidget("LunarisDarkButton", pager)
	parts.prevPage:setText("<")
	parts.prevPage:setSize({ width = mobile and 60 or 40, height = mobile and 44 or 26 })
	parts.prevPage:addAnchor(AnchorLeft, "parent", AnchorLeft)
	parts.prevPage:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
	parts.nextPage = g_ui.createWidget("LunarisDarkButton", pager)
	parts.nextPage:setText(">")
	parts.nextPage:setSize({ width = mobile and 60 or 40, height = mobile and 44 or 26 })
	parts.nextPage:addAnchor(AnchorRight, "parent", AnchorRight)
	parts.nextPage:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
	parts.pageLabel = g_ui.createWidget("WheelLine", pager)
	parts.pageLabel:addAnchor(AnchorHorizontalCenter, "parent", AnchorHorizontalCenter)
	parts.pageLabel:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
	WheelUI.onTap(parts.prevPage, function()
		state.gemPage = state.gemPage - 1
		A.refresh()
	end)
	WheelUI.onTap(parts.nextPage, function()
		state.gemPage = state.gemPage + 1
		A.refresh()
	end)
end

local SIDE = { { "gemPanel", "Gem" }, { "revealPanel", "Reveal" } }

function A.showSide(id)
	if not parts.sideChips then
		return
	end
	for _, entry in ipairs(SIDE) do
		parts[entry[1]]:setVisible(entry[1] == id)
	end
	WheelUI.setChip(parts.sideChips, id)
end

function A.build(panel, st, acts)
	state, actions = st, acts
	parts = {}
	for _, id in ipairs({ "revealPanel", "gemPanel", "centre", "sideTabs" }) do
		parts[id] = panel:recursiveGetChildById(id)
	end
	state.gemFilter = state.gemFilter or {}
	buildCentre(parts.centre)
	if state.mobile then
		-- (on a phone the side cards scroll by finger: beside the smallest wheel a gem's Lock and Dismantle ran past the
		-- card's bottom, out of reach; wheel.mobile.otui gives these cards no layout of their own)
		parts.gemList, parts.gemBar = WheelUI.scrollList(parts.gemPanel, 0)
		parts.gemList:getLayout():setSpacing(4)
		parts.revealList = WheelUI.scrollList(parts.revealPanel, 0)
		parts.revealList:getLayout():setSpacing(4)
	end
	if parts.sideTabs then
		local choices = {}
		for _, entry in ipairs(SIDE) do
			choices[#choices + 1] = { entry[1], tr(entry[2]) }
		end
		parts.sideChips = WheelUI.chips(parts.sideTabs, choices, "gemPanel", A.showSide, 40)
		parts.sideChips:fill("parent")
		A.showSide("gemPanel")
	end
end

-- the window's state and actions, before the tab is built (the search counts use them)
function A.attach(st, acts)
	state, actions = st, acts
end

function A.isBuilt()
	return parts ~= nil
end

function A.destroy()
	parts = nil
end

function A.refresh()
	if not parts then
		return
	end
	drawReveal()
	drawVessels()
	drawCards()
	drawGem()
end

-- a vessel clicked on the wheel: the list filtered by its domain
function A.filterDomain(domain)
	state.gemFilter = state.gemFilter or {}
	state.gemFilter.domain = domain
	state.gemPage = 1
	if parts then
		WheelUI.setChip(parts.domainChips, domain or "all")
		A.refresh()
	end
end
