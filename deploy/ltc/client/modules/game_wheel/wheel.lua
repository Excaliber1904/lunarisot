-- Lunaris Client: the Wheel of Destiny window (wheel chat, D52), our own, replacing OTClient's (its module is under a
-- proprietary licence we never use). This file keeps the window's state and talks to the server; the tabs draw it:
-- wheel_view.lua (the wheel), wheel_atelier.lua (gems), wheel_workshop.lua (mods); wheel_canvas.lua draws the wheel
-- from our own art; wheel_model.lua holds the rules and wheel_data.lua the numbers, made from our server's source.
--
-- The draft: changes wait for Apply ("unspent X of Y" and the pending list always in view), with Undo and Reset;
-- leaving with changes asks first. After Apply the window shows what the server kept and says what it refused.
-- Adding points works anywhere; taking saved points out, or changing a vessel, needs a protection zone (the server's
-- options byte; owner, 2026-10-03: any protection zone). Same module name and toggle(), so the Cyclopedia's wheel
-- button keeps working.
--
-- What is sent waits for its own answer: the first wheel message parsed after the queue really sent it (an older one
-- is no answer). A save the server dropped as "You are exhausted." goes once more; a gem action holds the next one
-- until its answer. The window opens only when the player asked for it: a wheel message after a close only updates
-- the state.

local window, topButton, currentTab, tourCard
local helpWindow, helpVeil -- the help ("How It Works"): it closes with the window
local lastRefusal -- the server's last "Your wheel was not saved: ..." text and when it came
-- does the player want the window? Set when they open it or ask for the wheel (toggle, show, or a request from outside
-- the module: WheelNet.onAsk), cleared when it closes. Apply and the gem actions bring a wheel message or two, and a
-- close right after them opened the window again
local wantOpen = false
-- the window's state: one table for the whole session (the tabs keep a reference to it), refilled by adopt()
local state = {}
local WINDOW_KEY = "Ctrl+Shift+W"
local KEY_CATEGORY, KEY_ACTION = "Windows", "Wheel of Destiny"
local SETTINGS = "lunaris-wheel"
local forceMobile = false -- (the design pictures: the phone layout on a PC)
-- a gem's next domain when it switches (the server's order: Green, Red, Purple, Blue; utils/tools.cpp)
local NEXT_DOMAIN = { [0] = 1, [1] = 3, [2] = 0, [3] = 2 }

local function D()
	return WheelModel.data()
end

-- ------------------------------------------------------------------------------------------- state
local function vesselsFrom(w)
	local vessels = {}
	for _, index in ipairs(w.socketed or {}) do
		for _, gem in ipairs(w.gems or {}) do
			if gem.index == index then
				vessels[gem.domain] = index
			end
		end
	end
	return vessels
end

local function stateFrom(w, mode)
	local base = WheelModel.newState(w)
	base.vessels = vesselsFrom(w)
	local old = state.server and state or nil
	return {
		server = w,
		base = base,
		draft = WheelModel.copy(base),
		history = {},
		mode = mode,
		canTakeOut = w.options == 1,
		step = old and old.step or 1,
		search = old and old.search or "",
		selected = old and old.selected or nil,
		side = old and old.side or nil,
		gemFilter = old and old.gemFilter or {},
		modFilter = old and old.modFilter or {},
		gemPage = old and old.gemPage or 1,
		modPage = old and old.modPage or 1,
		selectedGem = old and old.selectedGem or nil,
		selectedMod = old and old.selectedMod or nil,
		layout = old and old.layout or nil,
		mobile = old and old.mobile or nil,
		size = old and old.size or nil,
		metrics = old and old.metrics or nil,
		look = "a", -- (Classic Stone, the owner's choice: D57)
		colourBlind = g_settings.getBoolean(SETTINGS .. "/colourBlind", false),
	}
end

-- refills the one state table in place (the tabs hold it)
local function adopt(fresh)
	for k in pairs(state) do
		state[k] = nil
	end
	for k, v in pairs(fresh or {}) do
		state[k] = v
	end
end

-- ------------------------------------------------------------------------------------------- gems by place
-- A gem's index is its place in the server's list: a dismantle takes a gem out and every later gem moves down one, a
-- reveal adds one at the end (WHEEL-RESEARCH 2.1). A draft or a chosen gem kept over a new list finds its gem again.
local function sameMods(a, b)
	local x, y = a.mods or {}, b.mods or {}
	return a.quality == b.quality and x[1] == y[1] and x[2] == y[2] and x[3] == y[3]
end

-- every gem still at its place (a lock or a domain switch changes a gem where it is)
local function gemsInPlace(oldGems, newGems)
	if #newGems < #oldGems then
		return false
	end
	for i, gem in ipairs(oldGems) do
		local now = newGems[i]
		if not now or now.index ~= gem.index or not sameMods(now, gem) then
			return false
		end
	end
	return true
end

-- the index a gem of the old list has in the new one, or nil when it is gone: the same while the gems kept their
-- places, else the nearest at or below its old place with its domain, size and mods (the same lock first; gems alike in
-- all that work alike)
local function gemAfter(index, oldGems, newGems, inPlace)
	if index == nil or not oldGems then
		return nil
	end
	local old
	for _, gem in ipairs(oldGems) do
		if gem.index == index then
			old = gem
			break
		end
	end
	if not old then
		return nil
	end
	if inPlace then
		return index
	end
	local same, alike
	for _, gem in ipairs(newGems) do
		if gem.index <= index and gem.domain == old.domain and sameMods(gem, old) then
			alike = gem.index
			if gem.locked == old.locked then
				same = gem.index
			end
		end
	end
	return same or alike
end

-- the player's draft over a new wheel message: their slices, and each vessel as they left it. A vessel left as saved
-- follows the server's; a changed one keeps its gem wherever that gem is now, or empties when the gem is gone or no
-- longer fits it (oldGems, oldBase: the gem list and the saved wheel the draft was made on)
local function keepDraft(draft, oldGems, oldBase)
	local newGems = state.server.gems or {}
	local inPlace = oldGems ~= nil and gemsInPlace(oldGems, newGems)
	local slots, vessels = {}, {}
	for i = 1, 36 do
		slots[i] = draft.slots[i]
	end
	for domain = 0, 3 do
		local index = draft.vessels[domain]
		if oldBase and index == oldBase.vessels[domain] then
			vessels[domain] = state.base.vessels[domain]
		else
			index = gemAfter(index, oldGems, newGems, inPlace)
			for _, gem in ipairs(newGems) do
				if gem.index == index and gem.domain == domain then
					vessels[domain] = index
				end
			end
		end
	end
	state.draft.slots, state.draft.vessels = slots, vessels
end

-- ------------------------------------------------------------------------------------------- drawing
-- the top bar's button: its badge while points wait to be spent
local function updateTopButton()
	if topButton and state.server then
		local unused = WheelModel.unused(state.draft)
		topButton:setIcon(unused > 0 and "/images/lunaris/wheel_button_badge" or "/images/lunaris/wheel_button")
	end
end

local function refreshAll()
	if not state.server then
		return
	end
	state.extras = WheelView.revelationExtras(state.draft)
	state.searchCounts = { gems = WheelAtelier.searchCount(state.search), mods = WheelWorkshop.searchCount(state.search) }
	if currentTab == "wheel" then
		WheelView.refresh()
	elseif currentTab == "atelier" then
		WheelAtelier.refresh()
	elseif currentTab == "workshop" then
		WheelWorkshop.refresh()
	end
	updateTopButton()
end

local function hasChanges()
	return state.server ~= nil and #WheelModel.changes(state.base, state.draft) > 0
end

-- changes that closing the window would lose (none while the draft is the wheel being saved: the save goes on)
local function unsaved()
	if not hasChanges() then
		return false
	end
	local applying = state.applying
	return not (applying and #WheelModel.changes(applying.slots, state.draft) == 0)
end

-- a gem action on its way: no other, and no Apply, until its answer (a quick second click on Switch Domain paid twice,
-- and the answer can move the gems the draft names). A record older than 10 s is let go of
local function gemBusy()
	local pending = state.gemPending
	return pending ~= nil and g_clock.millis() - pending.at < 10000
end

local function remember()
	state.history[#state.history + 1] = WheelModel.copy(state.draft)
	if #state.history > 50 then
		table.remove(state.history, 1)
	end
end

local function notice(text)
	if modules.game_textmessage then
		modules.game_textmessage.displayFailureMessage(text)
	end
end

-- ------------------------------------------------------------------------------------------- actions (the tabs call these)
local actions = {}

-- add (delta > 0) or take out (delta < 0) points on a slice, as far as the rules allow; math.huge: fill or empty
function actions.change(id, delta)
	if not id or state.mode == "readonly" then
		return
	end
	local s = state.draft
	local before = s.slots[id]
	local target
	if delta > 0 then
		local room = WheelModel.room(s, id)
		target = before + math.min(room, delta)
	else
		local can = WheelView.canTake(id)
		target = before - math.min(can, -delta)
		-- never cut off a slice further out that has points
		while target < before do
			local ok = WheelModel.canRemove(s, id, before - target)
			if ok then
				break
			end
			target = target + 1
		end
		if target == before and before > 0 and WheelView.canTake(id) > 0 then
			local _, why, slot = WheelModel.canRemove(s, id, 1)
			if why == "needed" and slot then
				notice("Points cannot come out here: " .. WheelView.perk(slot).name .. " further out needs this slice full.")
			end
		end
	end
	if target ~= before then
		remember()
		s.slots[id] = target
	end
	state.selected = id
	state.pathPreview = nil
	if not WheelModel.isOpen(s, id) then
		state.pathPreview = WheelModel.pathTo(s, id)
	end
	refreshAll()
end

-- fill every slice on the cheapest path to a slice, centre first, as far as the points go
function actions.fillPath(id)
	local s = state.draft
	local path = WheelModel.pathTo(s, id)
	if not path then
		return
	end
	remember()
	for _, step in ipairs(path) do
		local room = WheelModel.room(s, step)
		if room <= 0 then
			break
		end
		s.slots[step] = s.slots[step] + room
	end
	state.pathPreview = nil
	refreshAll()
end

function actions.undo()
	local last = table.remove(state.history)
	if last then
		state.draft = last
		refreshAll()
	end
end

function actions.reset()
	if not hasChanges() then
		return
	end
	remember()
	state.draft = WheelModel.copy(state.base)
	refreshAll()
end

-- why the draft cannot go to the server as it is (it would be refused): "problems" or "zone"; nil when it can
local function saveBlocker()
	if #WheelModel.problems(state.draft) > 0 then
		return "problems"
	end
	if WheelModel.removes(state.base, state.draft) and not state.canTakeOut then
		return "zone"
	end
	return nil
end

-- the draft to the server, kept with the gem list and the saved wheel it was made on, to read the answer; retried: the
-- second go after "You are exhausted."
local function sendSave(retried)
	local vessels = {}
	for domain = 0, 3 do
		vessels[domain + 1] = state.draft.vessels[domain]
	end
	local applying = { slots = WheelModel.copy(state.draft), gems = state.server.gems, base = state.base, retried = retried }
	state.applying = applying
	WheelNet.save(state.draft.slots, vessels, function()
		-- (when it really goes out: the queue holds a save up to 1.1 s after its last send)
		applying.sentAt, applying.sentAfter = g_clock.millis(), WheelNet.parsed
	end)
	WheelNet.requestWheel(true) -- (an answer also when the server drops the save: the wheel as it is)
	if window then
		refreshAll()
	end
end

function actions.apply()
	if state.mode ~= "live" or not hasChanges() or state.applying or gemBusy() then
		return
	end
	local why = saveBlocker()
	if why == "problems" then
		notice(tr("This wheel cannot be saved: a slice is cut off or over its limit."))
		return
	elseif why == "zone" then
		-- (the wheel is asked again too: the window may not know yet that the player stands in one now)
		WheelNet.requestWheel(true)
		WheelUI.confirm(tr("Protection Zone Needed"), {
			tr("Taking points out, or changing a vessel, needs a protection zone: a temple, a depot, a house or a boat."),
			tr("Adding points works anywhere. Go to a protection zone and press Apply again."),
		}, tr("OK"), function() end, tr("Close"))
		return
	end
	sendSave(false)
end

-- the preview's level (the preview only): its points follow; from level 51 up to the level that fills every slice
function actions.previewLevel(delta)
	if state.mode ~= "preview" or state.demo or not state.server then
		return
	end
	local base, perLevel, capacity = D().levelBase or 50, D().pointsPerLevel or 1, 0
	for id = 1, 36 do
		capacity = capacity + D().slots[id].max
	end
	local top = base + math.ceil(capacity / perLevel)
	local level = math.max(base + 1, math.min(top, (state.previewLevel or base + 1) + delta))
	if level == state.previewLevel then
		return
	end
	state.previewLevel = level
	local points = (level - base) * perLevel
	state.server.points, state.base.points, state.draft.points = points, points, points
	for _, h in ipairs(state.history or {}) do
		h.points = points
	end
	refreshAll()
end

-- a preset into the draft (slots, vessels by domain), or the server's wheel again when slots is nil
function actions.loadWheel(slots, vessels)
	remember()
	if not slots then
		state.draft = WheelModel.copy(state.base)
		state.preset = nil
	else
		for i = 1, 36 do
			state.draft.slots[i] = slots[i] or 0
		end
		state.draft.vessels = {}
		for domain, index in pairs(vessels or {}) do
			state.draft.vessels[domain] = index
		end
	end
	state.pathPreview = nil
	refreshAll()
end

function actions.hasChanges()
	return hasChanges()
end

function actions.notice(text)
	notice(text)
end

function actions.presetsChanged()
	fillPresets()
end

function actions.searchChanged(text)
	state.search = text
	refreshAll()
end

function actions.openAtelier(domain)
	if window then
		local tab = window.tabBar:getTab(tr("Gem Atelier"))
		if tab then
			window.tabBar:selectTab(tab)
		end
		WheelAtelier.filterDomain(domain)
	end
end

-- a gem into its vessel (or out): part of the draft, saved with Apply
function actions.socket(gem, into)
	if state.mode == "readonly" then
		return
	end
	remember()
	if into then
		state.draft.vessels[gem.domain] = gem.index
	elseif state.draft.vessels[gem.domain] == gem.index then
		state.draft.vessels[gem.domain] = nil
	end
	refreshAll()
end

local function sendGemAction(name, param, pos)
	if state.mode ~= "live" or gemBusy() then
		return
	end
	local pending = { at = g_clock.millis() }
	local queued = WheelNet.gemAction(WheelNet.GEM_ACTIONS[name], param, pos, function()
		pending.sentAfter = WheelNet.parsed -- (its answer: a wheel message parsed after this)
	end)
	if not queued then
		notice(tr("That gem or mod cannot be sent to the server."))
		return
	end
	state.gemPending = pending
	WheelNet.requestWheel(true) -- (an answer also when the server refuses and only says why)
	if window then
		refreshAll()
	end
end

-- for the tabs: their buttons wait while a gem action is on its way
function actions.gemBusy()
	return gemBusy()
end

function actions.gemAction(name, gem)
	if gemBusy() then
		return
	end
	if name == "dismantle" then
		local yields = D().gems.dismantle and D().gems.dismantle[gem.quality + 1]
		local gives = yields and (yields.min .. " to " .. yields.max .. " " .. yields.kind .. " fragments") or tr("fragments")
		WheelUI.confirm(tr("Dismantle Gem"), {
			"Dismantle this " .. WheelTexts.QUALITIES[gem.quality]:lower() .. " gem? It gives " .. gives .. ".",
			tr("This cannot be undone."),
		}, tr("Dismantle"), function()
			sendGemAction("dismantle", gem.index)
		end)
	elseif name == "rotate" then
		-- (it is paid at once: asked first, as Dismantle, and the question also takes a quick second click)
		local cost = D().gems.rotate[gem.quality + 1]
		local to = WheelTexts.DOMAINS[NEXT_DOMAIN[gem.domain] or 0]
		WheelUI.confirm(tr("Switch Domain"), {
			"Move this " .. WheelTexts.QUALITIES[gem.quality]:lower() .. " gem to the " .. to.name .. " domain for " .. WheelTexts.number(cost) .. " gold?",
			tr("Its mods stay the same."),
		}, tr("Switch"), function()
			sendGemAction("rotate", gem.index)
		end)
	elseif name == "lock" then
		sendGemAction("lock", gem.index)
	end
end

function actions.reveal(quality)
	if gemBusy() then
		return
	end
	local cost = D().gems.reveal[quality + 1]
	WheelUI.confirm(tr("Reveal Gem"), {
		"Reveal a " .. WheelTexts.QUALITIES[quality]:lower() .. " gem for " .. WheelTexts.number(cost) .. " gold?",
		tr("Its domain and mods are chosen at random."),
	}, tr("Reveal"), function()
		sendGemAction("reveal", quality)
	end)
end

function actions.upgrade(mod)
	local why = WheelWorkshop.blocker(mod)
	if why then
		notice(why)
		return
	end
	local list = mod.supreme and D().mods.upgrade.supreme or D().mods.upgrade.basic
	local cost = list[mod.grade + 1]
	WheelUI.confirm(tr("Upgrade Mod"), {
		"Raise " .. WheelView.modName(mod.id, mod.supreme) .. " to grade " .. WheelTexts.GRADES[mod.grade + 2] .. "?",
		"It costs " .. cost.fragments .. " " .. (mod.supreme and "greater" or "lesser") .. " fragments and " .. WheelTexts.number(cost.gold) .. " gold.",
	}, tr("Upgrade"), function()
		sendGemAction("upgrade", mod.supreme and 0 or 1, mod.id)
	end)
end

-- ------------------------------------------------------------------------------------------- the window
-- the wheel's size and the window's from the screen (UI pixels): the biggest wheel that fits
local function layout()
	local root = rootWidget:getSize()
	local mobile = g_platform.isMobile() or forceMobile
	local size = WheelCanvas.SIZES[#WheelCanvas.SIZES]
	for _, S in ipairs(WheelCanvas.SIZES) do
		local fits
		if mobile then
			fits = S + 100 <= root.height - 8 and S + 36 + 380 <= root.width - 8
		else
			fits = S + 124 <= root.height - 8 and S + 548 <= root.width - 8
		end
		if fits then
			size = S
			break
		end
	end
	if mobile then
		local side = math.max(380, math.min(600, root.width - 8 - (size + 36)))
		local width = size + 36 + side
		local height = math.min(root.height - 8, size + 100)
		-- the Gem Atelier's and the Fragment Workshop's centre: beside the smallest wheel it takes room from their side
		-- column (in the wheel's 361 px the vessel and gem cards' texts ran past them; the side's cards had room to spare)
		local tabCentre = size < 431 and math.min(460, size + math.max(0, side - 380)) or size
		local tabSide = side - (tabCentre - size)
		return { mobile = true, size = size, width = width, height = height, metrics = { cardInner = side - 22, listInner = side - 34, centre = size, tabCentre = tabCentre, tabCardInner = tabSide - 22, tabListInner = tabSide - 34, tabHeight = height - 100 } }
	end
	-- (on the smaller wheel the slice card is shorter and the points card compact, so both fit beside it)
	return { mobile = false, size = size, width = size + 548, height = size + 124, metrics = { cardInner = 228, listInner = 216, centre = size, tabCentre = size, tabCardInner = 228, tabListInner = 216, tabHeight = size + 40, sliceHeight = size >= 500 and 330 or 295, compactPoints = size < 500 } }
end

local function sizePanel(panel, L)
	local holder = panel:recursiveGetChildById("canvasHolder")
	if holder then
		holder:setSize({ width = L.size, height = L.size })
	end
	local centre = panel:recursiveGetChildById("centre")
	if centre then
		centre:setWidth(L.metrics.tabCentre or L.size)
	end
end

local function onTabChange(_, tab)
	local key = tab.wheelKey
	currentTab = key
	if key == "atelier" and not WheelAtelier.isBuilt() then
		sizePanel(tab.tabPanel, state.layout)
		WheelAtelier.build(tab.tabPanel, state, actions)
	elseif key == "workshop" and not WheelWorkshop.isBuilt() then
		sizePanel(tab.tabPanel, state.layout)
		WheelWorkshop.build(tab.tabPanel, state, actions)
	end
	WheelUI.hideCard()
	refreshAll()
end

-- the header's list: the current wheel and every preset (with its points); choosing one loads it into the draft
function fillPresets()
	if not window then
		return
	end
	local combo = window.presetCombo
	combo.filling = true
	combo:clearOptions()
	combo:addOption(tr("Current Wheel"), 0)
	for i, preset in ipairs(WheelPresets.list()) do
		combo:addOption(preset.name .. " (" .. WheelTexts.number(preset.points or 0) .. ")", i)
	end
	combo:setCurrentOptionByData(state.preset or 0, true)
	combo.filling = false
end

local function onPresetChosen(combo, _, index)
	if combo.filling then
		return
	end
	local list = WheelPresets.list()
	local entry = list[index]
	WheelPresets.load(entry, function()
		state.preset = entry and index or nil
	end)
	-- (the list shows what is loaded: if the player kept editing, it goes back)
	scheduleEvent(function()
		if window then
			combo.filling = true
			combo:setCurrentOptionByData(state.preset or 0, true)
			combo.filling = false
		end
	end, 50)
end

local function createWindow()
	local L = layout()
	window = g_ui.displayUI(forceMobile and "wheel.mobile" or "wheel")
	window:setSize({ width = L.width, height = L.height })
	-- (an opaque backing in the window's own colour, under everything: the shared window art is 98% opaque, and a
	-- bright screen behind showed faintly through the lists)
	g_ui.createWidget("WheelWindowBacking", window):lower()
	window.windowTitle:setText(tr("Wheel of Destiny"))
	window.closeButton.onClick = requestClose
	if window.closeTarget then
		WheelUI.onTap(window.closeTarget, requestClose)
	end
	state.layout = L
	state.mobile = L.mobile
	state.size = L.size
	state.metrics = L.metrics
	window.helpButton:setText("?")
	WheelUI.onTap(window.helpButton, function()
		showHelp(1)
	end)
	window.tabBar:setContentWidget(window.tabContent)
	local wheelPanel = g_ui.createWidget("WheelTabPanel")
	local wheelTab = window.tabBar:addTab(tr("Wheel of Destiny"), wheelPanel)
	wheelTab.wheelKey = "wheel"
	sizePanel(wheelPanel, L)
	local atelierTab = window.tabBar:addTab(tr("Gem Atelier"), g_ui.createWidget("WheelAtelierPanel"))
	atelierTab.wheelKey = "atelier"
	local workshopTab = window.tabBar:addTab(tr("Fragment Workshop"), g_ui.createWidget("WheelWorkshopPanel"))
	workshopTab.wheelKey = "workshop"
	currentTab = "wheel"
	WheelPresets.attach(state, actions)
	window.presetCombo.onOptionChange = onPresetChosen
	WheelUI.onTap(window.presetsButton, function()
		WheelPresets.open()
	end)
	WheelAtelier.attach(state, actions)
	WheelWorkshop.attach(state, actions)
	WheelView.build(wheelPanel, state, actions)
	local slicePanel = wheelPanel:recursiveGetChildById("slicePanel")
	if slicePanel and L.metrics.sliceHeight then
		slicePanel:setHeight(L.metrics.sliceHeight)
	end
	-- (connected last: adding the first tab selects it, and the tabs draw only once built)
	connect(window.tabBar, { onTabChange = onTabChange })
	fillPresets()
end

local function closeHelp()
	if helpWindow and not helpWindow:isDestroyed() then
		helpWindow:destroy()
	end
	helpWindow = nil
	if helpVeil and not helpVeil:isDestroyed() then
		helpVeil:destroy()
	end
	helpVeil = nil
end

local function destroyWindow()
	-- (its small windows too: a question, a preset's name or code, the help; they stayed over the character list after
	-- a logout and acted on a wheel that was gone)
	WheelUI.closeAll()
	closeHelp()
	if tourCard and not tourCard:isDestroyed() then
		tourCard:destroy()
	end
	tourCard = nil
	WheelPresets.close()
	WheelUI.hideCard()
	WheelView.destroy()
	WheelAtelier.destroy()
	WheelWorkshop.destroy()
	if window then
		window:destroy()
		window = nil
	end
	currentTab = nil
end

function show(tabName)
	wantOpen = true
	if not state.server then
		if g_game.isOnline() then
			WheelNet.requestWheel()
		end
		return
	end
	if not window then
		createWindow()
	end
	if tabName then
		local tab = window.tabBar:getTab(tr(tabName))
		if tab then
			window.tabBar:selectTab(tab)
		end
	end
	window:show()
	window:raise()
	window:focus()
	if topButton then
		topButton:setOn(true)
	end
	refreshAll()
	if state.mode == "live" and not state.demo and not g_settings.getBoolean(SETTINGS .. "/toured", false) then
		scheduleEvent(function()
			showTour(1)
		end, 400)
	end
end

-- (a wheel message after this only updates the state: the window opens again when the player asks)
function hide()
	wantOpen = false
	destroyWindow()
	if topButton then
		topButton:setOn(false)
	end
end

-- closing with changes waiting asks first (not while they are being saved: the save goes on)
function requestClose()
	if state.mode == "live" and unsaved() then
		WheelUI.confirm(tr("Unsaved Changes"), {
			tr("Your changes to the wheel are not saved yet."),
			tr("Close anyway and lose them?"),
		}, tr("Close"), function()
			if state.server then
				state.draft = WheelModel.copy(state.base)
			end
			hide()
		end, tr("Keep Editing"))
		return
	end
	hide()
end

function isShown()
	return window ~= nil and window:isVisible()
end

function toggle()
	if isShown() then
		requestClose()
	elseif g_game.isOnline() then
		-- (a fresh wheel; a save or gem action on its way keeps its record, so its answer is still read)
		local applying, gemPending = state.applying, state.gemPending
		adopt(nil)
		state.applying, state.gemPending = applying, gemPending
		WheelNet.requestWheel()
	else
		show()
	end
end

-- ------------------------------------------------------------------------------------------- help
function showHelp(page)
	if helpWindow and not helpWindow:isDestroyed() then
		helpWindow:destroy()
	end
	page = math.max(1, math.min(#WheelTexts.HELP, page or 1))
	local entry = WheelTexts.HELP[page]
	if not helpVeil or helpVeil:isDestroyed() then
		helpVeil = WheelUI.veil()
	end
	helpWindow = g_ui.createWidget("WheelConfirmWindow", rootWidget)
	helpWindow:setSize({ width = 460, height = 268 })
	helpWindow.windowTitle:setText(tr("How It Works") .. " (" .. page .. " of " .. #WheelTexts.HELP .. ")")
	WheelUI.lines(helpWindow.lines, entry.title, "WheelCardTitle", nil, 400)
	for _, line in ipairs(entry.lines) do
		-- (a line with numbers is worked out from the data now: WheelTexts)
		WheelUI.lines(helpWindow.lines, type(line) == "function" and line() or line, "WheelLine", nil, 400)
	end
	helpWindow.cancel:setText(page > 1 and tr("Back") or tr("Close"))
	helpWindow.ok:setText(page < #WheelTexts.HELP and tr("Next") or tr("Done"))
	helpWindow.closeButton.onClick = closeHelp
	helpWindow.cancel.onClick = function()
		if page > 1 then
			showHelp(page - 1)
		else
			closeHelp()
		end
	end
	helpWindow.ok.onClick = function()
		if page < #WheelTexts.HELP then
			showHelp(page + 1)
		else
			closeHelp()
		end
	end
	-- the colour-blind colours (Okabe-Ito), on every page
	local toggle = g_ui.createWidget("LunarisToggle", helpWindow)
	toggle:addAnchor(AnchorLeft, "parent", AnchorLeft)
	toggle:addAnchor(AnchorBottom, "parent", AnchorBottom)
	toggle:setMarginLeft(18)
	toggle:setMarginBottom(54)
	toggle:setChecked(state.colourBlind == true)
	local label = g_ui.createWidget("WheelLine", helpWindow)
	label:setText(tr("Colour-blind colours"))
	label:addAnchor(AnchorLeft, "parent", AnchorLeft)
	label:addAnchor(AnchorBottom, "parent", AnchorBottom)
	label:setMarginLeft(74)
	label:setMarginBottom(60)
	connect(toggle, { onCheckChange = function(_, checked)
		g_settings.set(SETTINGS .. "/colourBlind", checked)
		state.colourBlind = checked
		if window then
			WheelView.buildCanvas()
			refreshAll()
		end
	end })
	helpWindow:show()
	helpWindow:raise()
	helpWindow:focus()
end

-- ------------------------------------------------------------------------------------------- the first-time tour
local TOUR = {
	{ title = "Your Wheel", lines = { "Click a slice to see what it gives.", "Right click fills it (on a phone: hold it)." }, target = "canvasHolder" },
	{ title = "Adding Points", lines = { "Use + and Max, or choose a step.", "Changes wait until you press Apply." }, target = "slicePanel" },
	{ title = "Saving", lines = { "Apply saves your wheel.", "Moving points needs a protection zone." }, target = "applyButton" },
}

local function closeTour()
	if tourCard and not tourCard:isDestroyed() then
		tourCard:destroy()
	end
	tourCard = nil
end

function showTour(step)
	closeTour()
	local entry = TOUR[step]
	if not entry or not window then
		g_settings.set(SETTINGS .. "/toured", true)
		return
	end
	tourCard = g_ui.createWidget("WheelTourCard", rootWidget)
	tourCard.step:setText(step .. " of " .. #TOUR)
	tourCard.title:setText(tr(entry.title))
	for _, line in ipairs(entry.lines) do
		WheelUI.lines(tourCard.lines, tr(line), "WheelLine", nil, 280)
	end
	tourCard.next:setText(step < #TOUR and tr("Next") or tr("Done"))
	WheelUI.onTap(tourCard.next, function()
		showTour(step + 1)
	end)
	WheelUI.onTap(tourCard.skip, function()
		g_settings.set(SETTINGS .. "/toured", true)
		closeTour()
	end)
	-- beside its part of the window, inside the screen
	local target = window:recursiveGetChildById(entry.target)
	local root = rootWidget:getSize()
	local x, y = 40, 40
	if target then
		local at, size = target:getPosition(), target:getSize()
		x = at.x + math.floor((size.width - tourCard:getWidth()) / 2)
		y = entry.target == "applyButton" and (at.y - tourCard:getHeight() - 10) or (at.y + math.floor((size.height - tourCard:getHeight()) / 2))
	end
	tourCard:setPosition({ x = math.max(8, math.min(root.width - tourCard:getWidth() - 8, x)), y = math.max(8, math.min(root.height - tourCard:getHeight() - 8, y)) })
	tourCard:raise()
end

-- ------------------------------------------------------------------------------------------- the server
-- the save's answer: what the server kept against what was sent, said when it is not all. old: the draft, gem list and
-- saved wheel before this message (the draft only while the window was open)
local function onSaveAnswer(applying, old)
	local sent = applying.slots
	local missed = {}
	for id = 1, 36 do
		if state.base.slots[id] ~= sent.slots[id] then
			missed[#missed + 1] = WheelView.perk(id, state.server.vocation).name
		end
	end
	for domain = 0, 3 do
		if state.base.vessels[domain] ~= sent.vessels[domain] then
			missed[#missed + 1] = WheelTexts.DOMAINS[domain].name .. " vessel"
		end
	end
	local refusal = lastRefusal
	lastRefusal = nil
	if #missed == 0 then
		-- kept; changes made while it was on its way stay waiting
		if old.draft and #WheelModel.changes(sent, old.draft) > 0 then
			keepDraft(old.draft, old.gems, old.base)
		end
	elseif refusal and refusal.at >= (applying.sentAt or 0) then
		-- (the server says why it refused a save: "Your wheel was not saved: ...", a02-save-check.diff; shown again so
		-- it stays on screen)
		notice(refusal.text)
	elseif applying.exhausted then
		-- dropped unread ("You are exhausted.": another window's action within its last second): the player's wheel
		-- stays the draft and goes once more by itself, then waits for Apply
		keepDraft(sent, applying.gems, applying.base)
		if not applying.retried and saveBlocker() == nil then
			sendSave(true)
		else
			notice(window and tr("The server was busy, so your wheel was not saved. Press Apply again.") or tr("The server was busy, so your wheel was not saved."))
		end
	else
		notice("The server did not keep every change (" .. table.concat(missed, ", ") .. "). The wheel shows what it kept.")
	end
end

local function onWheel(w)
	if not g_game.isOnline() then
		return
	end
	local player = g_game.getLocalPlayer()
	local own = player and w.ownerId == player:getId()
	if not w.canUse then
		-- not yet eligible: say why, and offer the preview (when the player asked for the wheel)
		local voc = player and player:getVocation() or 0
		local asked = wantOpen
		hide()
		if asked then
			WheelUI.confirm(tr("Wheel of Destiny"), {
				tr("Your wheel opens at level 51, once your character is promoted."),
				tr("Meanwhile, plan one in the Preview: nothing is saved."),
			}, tr("Preview"), function()
				openPreview(voc)
			end, tr("Close"))
		end
		return
	end
	-- what is on its way: its answer is the first wheel message parsed after the queue really sent it (Apply or a gem
	-- action brought in an older message that was still coming: a false "did not keep every change")
	local serial = WheelNet.serial(w)
	local applying, gemPending = state.applying, state.gemPending
	local answered = applying ~= nil and applying.sentAfter ~= nil and serial > applying.sentAfter
	local gemAnswered = gemPending ~= nil and gemPending.sentAfter ~= nil and serial > gemPending.sentAfter
	local sameOwner = state.server ~= nil and state.server.ownerId == w.ownerId
	local keep = window ~= nil and sameOwner
	local old = {
		gems = sameOwner and state.server.gems or nil,
		base = sameOwner and state.base or nil,
		selected = sameOwner and state.selectedGem or nil,
		draft = keep and state.draft or nil,
	}
	local hadChanges = keep and hasChanges()
	adopt(stateFrom(w, own and "live" or "readonly"))
	-- the chosen gem by the gem, not by its old place
	local newGems = w.gems or {}
	state.selectedGem = gemAfter(old.selected, old.gems, newGems, old.gems ~= nil and gemsInPlace(old.gems, newGems))
	if not gemAnswered then
		state.gemPending = gemPending
	end
	if answered then
		onSaveAnswer(applying, old)
	else
		state.applying = applying -- (still on its way)
		if hadChanges and old.draft then
			-- new level points, gems or a protection zone while editing: keep the player's draft
			keepDraft(old.draft, old.gems, old.base)
		end
	end
	-- (the window opens only when the player asked for it; after a close the message only updates the state)
	if window then
		refreshAll()
	elseif wantOpen then
		show()
	else
		updateTopButton()
	end
end

-- the server never says when levels, gold, gems or scrolls change: ask again while the window is open
local function askAgain()
	if window and state.server and state.mode ~= "preview" and not hasChanges() then
		WheelNet.requestWheel(true)
	end
end

-- in a protection zone, by the player's state icons (the same zone as the wheel's options byte: player_wheel.cpp)
local function inProtectionZone(states)
	local pz = (PlayerStates and PlayerStates.Pz) or 16384
	return math.floor((tonumber(states) or 0) / pz) % 2 == 1
end

-- entering or leaving a protection zone changes what the window may do (take points out, the Gem Atelier, the Fragment
-- Workshop) and the server does not send the wheel again for it: ask (a draft is kept)
local function onStatesChange(_, now, before)
	if window and state.server and state.mode == "live" and not state.demo and inProtectionZone(now) ~= inProtectionZone(before) then
		WheelNet.requestWheel(true)
	end
end

local function onTextMessage(_, text)
	if type(text) ~= "string" then
		return
	end
	if text == "You are exhausted." then
		-- the server drops a save, a gem action or a request within its gap after any window's action (a spell cast too
		-- soon says the same): a save on its way may have been dropped (its answer tells), and whatever waits for a
		-- wheel message asks again
		local applying = state.applying
		if applying and applying.sentAfter then
			applying.exhausted = true
		end
		if window or wantOpen or applying or state.gemPending then
			scheduleEvent(function()
				-- (checked again: the window may have closed meanwhile, and the answer opened it again)
				if window or wantOpen or state.applying or state.gemPending then
					WheelNet.requestWheel(true)
				end
			end, 1100)
		end
	elseif text:find("Your wheel was not saved:", 1, true) == 1 then
		lastRefusal = { text = text, at = g_clock.millis() }
	elseif text:find("promotion points", 1, true) then
		-- a promotion scroll was read: the points changed, and the server does not say so
		scheduleEvent(askAgain, 600)
	end
end

-- gold, gems and fragments come as balances: the open window shows the new numbers (no request needed)
local balanceEvent
local function onBalance()
	if window and not balanceEvent then
		balanceEvent = scheduleEvent(function()
			balanceEvent = nil
			refreshAll()
		end, 200)
	end
end

-- ------------------------------------------------------------------------------------------- preview
-- a planner for a character who cannot use the wheel yet (and the design pictures): nothing is saved
function openPreview(voc, level, demo)
	local player = g_game.getLocalPlayer()
	voc = voc or 1
	local wheelVoc = voc % 10 -- (the client's ids: 1-5, promoted 11-15; the wheel's: 1 knight .. 5 monk)
	-- (the character's own level, at least 100: below level 51 there would be no point to plan with; the bar's
	-- level buttons change it)
	level = level or math.max(100, player and player:getLevel() or 0)
	local w = {
		ownerId = player and player:getId() or 0, canUse = true, options = 1, vocation = math.max(1, math.min(5, wheelVoc)),
		points = math.max(0, level - (D().levelBase or 50)), extraPoints = 0, slots = {}, scrolls = {}, monkBonus = 0,
		socketed = {}, gems = {}, basicGrades = {}, supremeGrades = {}, basicOrder = {}, supremeOrder = {},
	}
	for i = 1, 36 do
		w.slots[i] = 0
	end
	destroyWindow()
	adopt(stateFrom(w, "preview"))
	state.previewLevel = level
	state.presets = {}
	if demo then
		demo(state)
	end
	show()
end

-- ------------------------------------------------------------------------------------------- pictures and tests
-- the pictures (deploy/ltc/login-shot.ps1 -Lua "modules.game_wheel.preview('Gem Atelier')"; the second argument, once the
-- look, is no longer used): a level 570
-- druid with a planned wheel, gems and grades, shown as if live; in the game the window shows the character's own
function preview(tabName, _, colourBlind, selected, mobile)
	forceMobile = mobile == true
	g_settings.set(SETTINGS .. "/colourBlind", colourBlind == true)
	openPreview(4, 570, function(s)
		local w = s.server
		w.gems = {
			{ index = 0, locked = true, domain = 0, quality = 2, mods = { 4, 31, 62 } },
			{ index = 1, locked = false, domain = 1, quality = 1, mods = { 3, 37 } },
			{ index = 2, locked = false, domain = 2, quality = 0, mods = { 30 } },
			{ index = 3, locked = false, domain = 3, quality = 2, mods = { 5, 38, 2 } },
			{ index = 4, locked = false, domain = 0, quality = 0, mods = { 1 } },
			{ index = 5, locked = false, domain = 1, quality = 2, mods = { 6, 33, 64 } },
			{ index = 6, locked = false, domain = 2, quality = 1, mods = { 27, 44 } },
			{ index = 7, locked = false, domain = 3, quality = 0, mods = { 12 } },
			{ index = 8, locked = true, domain = 0, quality = 1, mods = { 9, 48 } },
			{ index = 9, locked = false, domain = 2, quality = 2, mods = { 15, 46, 5 } },
			{ index = 10, locked = false, domain = 1, quality = 0, mods = { 0 } },
		}
		w.basicOrder = D().mods.basicOrder
		w.supremeOrder = D().mods.supremeOrder[4]
		for _, id in ipairs(w.basicOrder) do
			w.basicGrades[id] = 0
		end
		for _, id in ipairs(w.supremeOrder) do
			w.supremeGrades[id] = 0
		end
		w.basicGrades[31], w.basicGrades[4], w.basicGrades[37], w.basicGrades[3] = 2, 1, 3, 1
		w.supremeGrades[62], w.supremeGrades[64] = 1, 3
		w.socketed = { 0, 5, 3 }
		s.mode = "live"
		s.canTakeOut = true
		s.demo = { BANK_BALANCE = 48250000, GOLD_EQUIPPED = 1234567, LESSER_GEMS = 12, REGULAR_GEMS = 4, GREATER_GEMS = 1, LESSER_FRAGMENT = 23, GREATER_FRAGMENT = 6 }
		local base = WheelModel.newState(w)
		base.vessels = vesselsFrom(w)
		-- a saved wheel: the paths to a few perks filled, centre first
		local reserve = 40
		for _, target in ipairs({ 13, 9, 3, 29, 26, 22, 27, 34 }) do
			for _, id in ipairs(WheelModel.pathTo(base, target) or {}) do
				local room = math.min(D().slots[id].max - base.slots[id], WheelModel.unused(base) - reserve)
				if room > 0 and WheelModel.isOpen(base, id) then
					base.slots[id] = base.slots[id] + room
				end
			end
		end
		s.base = base
		s.draft = WheelModel.copy(base)
		-- the draft: a few points added since (waiting for Apply), one slice part filled
		for _, id in ipairs({ 8, 2, 33 }) do
			local room = math.min(WheelModel.room(s.draft, id), 23)
			if room > 0 then
				s.draft.slots[id] = s.draft.slots[id] + room
				break
			end
		end
		local saved = WheelCodec.encode(4, base.slots, {})
		s.presets = { { name = "Hunting", points = WheelModel.spent(base), code = saved }, { name = "Boss Fights", points = WheelModel.spent(base), code = saved }, { name = "Team Hunt", points = WheelModel.spent(base), code = saved } }
		s.history = { WheelModel.copy(base) }
		s.selected = selected or 8
		if not WheelModel.isOpen(s.draft, s.selected) then
			s.pathPreview = WheelModel.pathTo(s.draft, s.selected)
		end
	end)
	if tabName then
		show(tabName)
	end
end

-- for tests: the window's state (nil before the first wheel message)
function get()
	return state.server and state or nil
end

-- for tests: what the tabs call (apply, gemAction, gemBusy, socket, ...)
function getActions()
	return actions
end

-- ------------------------------------------------------------------------------------------- start and stop
local function onGameStart()
	wantOpen = false
	destroyWindow()
	adopt(nil)
end

local function onGameEnd()
	wantOpen = false
	destroyWindow()
	adopt(nil)
	WheelNet.clearQueue()
end

function init()
	g_ui.importStyle("wheel_styles")
	WheelModel.setData(WheelData)
	WheelNet.register()
	table.insert(WheelNet.listeners, onWheel)
	-- (a request for the wheel from outside the module is for the window: it opens with the answer)
	WheelNet.onAsk = function()
		wantOpen = true
	end
	connect(g_game, { onGameStart = onGameStart, onGameEnd = onGameEnd, onTextMessage = onTextMessage, onResourcesBalanceChange = onBalance })
	connect(LocalPlayer, { onLevelChange = askAgain, onStatesChange = onStatesChange })
	if modules.client_topmenu then
		topButton = modules.client_topmenu.addRightGameToggleButton("lunarisWheelButton", tr("Wheel of Destiny") .. " (" .. WINDOW_KEY .. ")", "/images/lunaris/wheel_button", toggle)
	end
	Keybind.new(KEY_CATEGORY, KEY_ACTION, WINDOW_KEY, "")
	Keybind.bind(KEY_CATEGORY, KEY_ACTION, {
		{
			type = KEY_DOWN,
			callback = function()
				if g_game.isOnline() then
					toggle()
				end
			end,
		},
	})
end

function terminate()
	disconnect(g_game, { onGameStart = onGameStart, onGameEnd = onGameEnd, onTextMessage = onTextMessage, onResourcesBalanceChange = onBalance })
	disconnect(LocalPlayer, { onLevelChange = askAgain, onStatesChange = onStatesChange })
	WheelNet.onAsk = nil
	WheelNet.unregister()
	WheelNet.listeners = {}
	destroyWindow()
	closeHelp()
	Keybind.delete(KEY_CATEGORY, KEY_ACTION)
	if topButton then
		topButton:destroy()
		topButton = nil
	end
	adopt(nil)
end
