-- Lunaris Client: the Wheel of Destiny's presets (wheel chat, D52; at most 10, owner D55). A preset is a build code in
-- the official format (wheel_codec.lua), saved per character on this computer (g_settings, like the Helper); the
-- server keeps none. New (empty, from the current wheel, or an imported code or planner link), rename, save the current
-- wheel into one, copy its code or link, delete (never the last). Loading one fills the draft: Apply and the
-- protection-zone rule still apply.
--
-- Every code is checked before use: the vocation, each slice's capacity (a code over it is no wheel: refused), the
-- slices our server can reach (its own neighbour lists, the same as the official planner's since
-- deploy/canary/fixes/b08-slot-3-neighbour.diff: a slice cut off from the centre is left empty, and said), the mods our
-- server knows, and a revealed gem of the player's own for each vessel. Nothing fails silently: what doesn't fit is
-- listed.

WheelPresets = {}
local P = WheelPresets
local MAX = 10
local WARN, QUIET = "#f0d68a", "#9aa3c0"
-- a stored name starts with this: OTClient's settings file reads some whole values back as something else ("~" and "|"
-- as nothing, "[a, b]" as a list, numbers and yes/no as values), and a preset whose name came back as nothing was
-- dropped, then erased by the next save
local NAME_TAG = "n:"

local state, actions, window, selected
local buttonHeight = 28 -- (the buttons' height: on a phone from the screen, P.open)

function P.attach(st, acts)
	state, actions = st, acts
end

-- ------------------------------------------------------------------------------------------- storage
local function key()
	local player = g_game.getLocalPlayer()
	return "lunaris-wheel/presets/" .. (player and player:getName() or "preview")
end

-- a name as the settings file gives it back: with its tag, or one stored before the tag as the file read it (a number,
-- yes/no, a list); nil when nothing is left of it
local function storedName(value)
	if type(value) == "string" then
		return value:sub(1, #NAME_TAG) == NAME_TAG and value:sub(#NAME_TAG + 1) or value
	elseif type(value) == "number" or type(value) == "boolean" then
		return tostring(value)
	elseif type(value) == "table" then
		local parts = {}
		for _, v in ipairs(value) do
			parts[#parts + 1] = tostring(v)
		end
		return #parts > 0 and ("[" .. table.concat(parts, ", ") .. "]") or nil
	end
	return nil
end

function P.list()
	if state.mode == "preview" or state.demo then
		state.presets = state.presets or {}
		return state.presets
	end
	local list = {}
	-- (g_settings gives a numbered list back with text keys "1", "2": read every entry and sort by its order)
	for _, entry in pairs(g_settings.getNode(key()) or {}) do
		if type(entry) == "table" and entry.code ~= nil then
			list[#list + 1] = { name = storedName(entry.name), code = tostring(entry.code), points = tonumber(entry.points) or 0, order = tonumber(entry.order) or 0 }
		end
	end
	table.sort(list, function(a, b)
		return a.order < b.order
	end)
	-- (a preset whose name was lost stays, under a plain one: its wheel is still there)
	for i, entry in ipairs(list) do
		if not entry.name or entry.name == "" then
			entry.name = "Preset " .. i
		end
	end
	return list
end

local function store(list)
	for i, entry in ipairs(list) do
		entry.order = i
	end
	if state.mode == "preview" or state.demo then
		state.presets = list
		return
	end
	local node = {}
	for i, entry in ipairs(list) do
		node[tostring(i)] = { name = NAME_TAG .. entry.name, code = entry.code, points = entry.points, order = i }
	end
	g_settings.setNode(key(), node)
	g_settings.save()
end

-- a name as typed, made safe to keep: control signs (a pasted line break would break the settings file) as spaces, no
-- spaces around it; nil for a text far too long to be a name (trimmed only after: a trim costs the square of its length)
local function cleanName(name)
	name = tostring(name or "")
	if #name > 200 then
		return nil
	end
	return (name:gsub("%c", " "):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function spent(slots)
	local n = 0
	for i = 1, 36 do
		n = n + (slots[i] or 0)
	end
	return n
end

-- the draft as a code (each vessel's gem as its mods)
function P.codeOf(s)
	local vessels = {}
	for domain = 0, 3 do
		local index = s.vessels[domain]
		for _, gem in ipairs(state.server.gems or {}) do
			if index ~= nil and gem.index == index then
				vessels[domain] = { gem.mods[1], gem.mods[2], gem.mods[3] }
			end
		end
	end
	return WheelCodec.encode(s.vocation, s.slots, vessels)
end

-- ------------------------------------------------------------------------------------------- checking a code
-- a code for this character: { slots, vessels (gem index by domain), notes = { { text, colour } } } or nil, why
function P.check(code)
	if not (state.server and state.draft) then
		return nil, tr("The wheel is closed.") -- (a question left open over a logout: nothing to check against)
	end
	local w, why = WheelCodec.decode(code)
	if not w then
		return nil, why
	end
	local voc = state.draft.vocation
	if w.vocation ~= voc then
		return nil, "This code is for a " .. WheelTexts.VOCATIONS[w.vocation] .. "; your character is a " .. WheelTexts.VOCATIONS[voc] .. "."
	end
	local D = WheelModel.data()
	for id = 1, 36 do
		if (w.slots[id] or 0) > D.slots[id].max then
			return nil, "This code puts " .. w.slots[id] .. " points into a slice that holds " .. D.slots[id].max .. ": it is no valid wheel."
		end
	end
	local notes = {}
	-- what our server can reach (its own neighbour lists): the rest is left empty
	local test = WheelModel.newState({ vocation = voc, points = 100000, slots = w.slots })
	local removed = 0
	while true do
		local cut
		for _, p in ipairs(WheelModel.problems(test)) do
			if p.kind == "cut" then
				cut = p.slot
				break
			end
		end
		if not cut then
			break
		end
		test.slots[cut] = 0
		removed = removed + 1
	end
	if removed > 0 then
		notes[#notes + 1] = { removed .. (removed == 1 and " slice is" or " slices are") .. " not linked to the centre by full slices and stay empty.", WARN }
	end
	-- each vessel: mods our server knows, and a revealed gem of yours with the same domain and mods
	local vessels = {}
	local basic, supreme = state.server.basicGrades or {}, state.server.supremeGrades or {}
	for domain = 0, 3 do
		local mods = w.vessels[domain]
		if mods then
			local known = basic[mods[1]] ~= nil and (mods[2] == nil or basic[mods[2]] ~= nil) and (mods[3] == nil or supreme[mods[3]] ~= nil)
			local found
			for _, gem in ipairs(state.server.gems or {}) do
				if gem.domain == domain and #gem.mods == #mods and gem.mods[1] == mods[1] and gem.mods[2] == mods[2] and gem.mods[3] == mods[3] then
					found = gem
					break
				end
			end
			local where = WheelTexts.DOMAINS[domain].name
			if not known then
				notes[#notes + 1] = { "The " .. where .. " gem has a mod LunarisOT doesn't have: its vessel stays empty.", WARN }
			elseif found then
				vessels[domain] = found.index
			else
				notes[#notes + 1] = { "You have no " .. where .. " gem with these mods: its vessel stays empty.", QUIET }
			end
		end
	end
	if w.short then
		notes[#notes + 1] = { "The code is shorter than usual: its gems were left out.", QUIET }
	end
	if spent(test.slots) > WheelModel.available(state.draft) then
		notes[#notes + 1] = { "It needs " .. spent(test.slots) .. " points; you have " .. WheelModel.available(state.draft) .. ". Keep it for later, or take points out before you apply it.", WARN }
	end
	return { slots = test.slots, vessels = vessels, notes = notes, legacy = w.legacy }
end

-- ------------------------------------------------------------------------------------------- the small windows
local function ask(title, question, value, onOk)
	local veil = WheelUI.veil()
	local w = g_ui.createWidget("WheelInputWindow", rootWidget)
	WheelUI.track(w) -- (closed with the wheel's window and at logout)
	w.windowTitle:setText(title)
	w.question:setText(question)
	w.field:setText(value or "")
	if state.mobile then
		w.field:setHeight(40)
	end
	local function close()
		if not w:isDestroyed() then
			w:unlock()
			w:destroy()
		end
		if not veil:isDestroyed() then
			veil:destroy()
		end
	end
	w.onDestroy = close
	w.closeButton.onClick = close
	w.cancel.onClick = close
	w.ok.onClick = function()
		local why = onOk(w.field:getText())
		if why then
			w.problem:setText(table.concat(WheelUI.wrap(why, w:getWidth() - 40, "WheelLine"), "\n"))
		else
			close()
		end
	end
	w.field.onKeyDown = function(_, keyCode)
		if keyCode == KeyEnter then
			w.ok.onClick()
			return true
		end
		return false
	end
	w:show()
	w:raise()
	w.field:focus()
	w:lock()
end

local function tell(title, notes)
	local texts = {}
	for _, n in ipairs(notes) do
		texts[#texts + 1] = n[1]
	end
	WheelUI.confirm(title, texts, tr("OK"), function() end, tr("Close"))
end

-- ------------------------------------------------------------------------------------------- loading
-- a preset (or the server's wheel when entry is nil) into the draft, asked first when changes are waiting
function P.load(entry, after)
	local function go()
		if not entry then
			actions.loadWheel(nil)
		else
			local r, why = P.check(entry.code)
			if not r then
				tell(tr("Preset Not Loaded"), { { why } })
				return
			end
			actions.loadWheel(r.slots, r.vessels)
			if #r.notes > 0 then
				tell(entry.name, r.notes)
			end
		end
		if after then
			after()
		end
	end
	if actions.hasChanges() then
		WheelUI.confirm(tr("Unsaved Changes"), {
			tr("Your changes to the wheel are not saved yet."),
			entry and ("Load " .. entry.name .. " anyway and lose them?") or tr("Go back to your current wheel and lose them?"),
		}, entry and tr("Load") or tr("Go Back"), go, tr("Keep Editing"))
	else
		go()
	end
end

-- ------------------------------------------------------------------------------------------- the presets window
local refresh

local function addPreset(name, code)
	local list = P.list()
	if #list >= MAX then
		return "You have " .. MAX .. " presets, the most there can be. Delete one first."
	end
	name = cleanName(name)
	if name == "" then
		return tr("Give it a name.")
	end
	if not name or #name > 24 then
		return tr("A name of 24 letters or fewer, please.")
	end
	for _, e in ipairs(list) do
		if e.name:lower() == name:lower() then
			return tr("A preset with that name exists already.")
		end
	end
	local w = WheelCodec.decode(code)
	list[#list + 1] = { name = name, code = code, points = w and spent(w.slots) or 0 }
	store(list)
	selected = #list
	refresh()
	actions.presetsChanged()
	return nil
end

local function button(text, enabled, fn)
	local b = g_ui.createWidget(enabled == "gold" and "LunarisGoldButton" or "LunarisDarkButton", window.buttons)
	b:setText(text)
	b:setHeight(state.mobile and buttonHeight or 28)
	b:setEnabled(enabled ~= false)
	WheelUI.onTap(b, fn)
	return b
end

refresh = function()
	if not window or window:isDestroyed() then
		return
	end
	local list = P.list()
	if selected and selected > #list then
		selected = #list > 0 and #list or nil
	end
	window.rows:destroyChildren()
	for i, entry in ipairs(list) do
		local row = g_ui.createWidget("WheelPresetRow", window.rows)
		row:setHeight(state.mobile and 44 or 30)
		row.name:setText(entry.name)
		row.info:setText(WheelTexts.number(entry.points) .. " points")
		row:setChecked(i == selected)
		WheelUI.onTap(row, function()
			selected = i
			refresh()
		end)
	end
	if #list == 0 then
		WheelUI.lines(window.rows, tr("No presets yet. Save your current wheel as one, or import a code."), "WheelNoteLine", nil, 300)
	end
	window.buttons:destroyChildren()
	local entry = selected and list[selected]
	local full = #list >= MAX
	button(tr("Load"), entry ~= nil and "gold", function()
		P.load(entry, function()
			window.closeButton.onClick()
		end)
	end)
	button(tr("New From Current"), not full, function()
		ask(tr("New Preset"), tr("A name for your current wheel:"), "", function(name)
			return addPreset(name, P.codeOf(state.draft))
		end)
	end)
	button(tr("New Empty"), not full, function()
		ask(tr("New Preset"), tr("A name for the empty wheel:"), "", function(name)
			local empty = {}
			for i = 1, 36 do
				empty[i] = 0
			end
			return addPreset(name, WheelCodec.encode(state.draft.vocation, empty, {}))
		end)
	end)
	button(tr("Import Code"), not full, function()
		ask(tr("Import a Code"), tr("Paste a wheel code or a planner link:"), "", function(text)
			local r, why = P.check(text)
			if not r then
				return why
			end
			local code = text:match("[?&]code=([%w%-_%.~]+)") or text:gsub("%s", "")
			if r.legacy then
				code = WheelCodec.encode(state.draft.vocation, r.slots, {})
			end
			-- (the first free number from the count up: after a delete, "Imported" and the count could be taken, and every
			-- import was refused as a name that exists already)
			local list, taken = P.list(), {}
			for _, e in ipairs(list) do
				taken[e.name:lower()] = true
			end
			local n = #list + 1
			while taken["imported " .. n] do
				n = n + 1
			end
			local problem = addPreset("Imported " .. n, code)
			if problem then
				return problem
			end
			if #r.notes > 0 then
				tell(tr("Code Imported"), r.notes)
			end
			return nil
		end)
	end)
	button(tr("Save Current Here"), entry ~= nil, function()
		WheelUI.confirm(tr("Save Into Preset"), { "Replace " .. entry.name .. " with your current wheel?" }, tr("Replace"), function()
			local l = P.list()
			l[selected].code = P.codeOf(state.draft)
			l[selected].points = spent(state.draft.slots)
			store(l)
			refresh()
			actions.presetsChanged()
		end)
	end)
	button(tr("Rename"), entry ~= nil, function()
		ask(tr("Rename Preset"), tr("A new name:"), entry.name, function(name)
			name = cleanName(name)
			if not name or name == "" or #name > 24 then
				return tr("A name of 1 to 24 letters, please.")
			end
			local l = P.list()
			if not l[selected] then
				return tr("That preset is gone.")
			end
			-- (names stay apart, as New checks; its own name, in any case, stays allowed)
			for i, e in ipairs(l) do
				if i ~= selected and e.name:lower() == name:lower() then
					return tr("A preset with that name exists already.")
				end
			end
			l[selected].name = name
			store(l)
			refresh()
			actions.presetsChanged()
			return nil
		end)
	end)
	button(tr("Copy Code"), entry ~= nil, function()
		g_window.setClipboardText(entry.code)
		actions.notice("Copied the code of " .. entry.name .. ".")
	end)
	button(tr("Copy Planner Link"), entry ~= nil, function()
		g_window.setClipboardText(WheelCodec.link(entry.code))
		actions.notice("Copied the planner link of " .. entry.name .. ".")
	end)
	button(tr("Delete"), entry ~= nil and #list > 1, function()
		WheelUI.confirm(tr("Delete Preset"), { "Delete " .. entry.name .. "? This cannot be undone." }, tr("Delete"), function()
			local l = P.list()
			table.remove(l, selected)
			store(l)
			refresh()
			actions.presetsChanged()
		end)
	end)
	window.notes:destroyChildren()
	WheelUI.lines(window.notes, #list .. " of " .. MAX .. " presets, saved on this computer for this character. The planner on tibia.com shows today's values, which differ from LunarisOT's.", "WheelNoteLine", nil, 320)
end

-- select: a preset to pick first (the pictures and tests)
function P.open(select)
	if window and not window:isDestroyed() then
		window:raise()
		return
	end
	local veil = WheelUI.veil()
	window = g_ui.createWidget("WheelPresetsWindow", rootWidget)
	window.onDestroy = function()
		if not veil:isDestroyed() then
			veil:destroy()
		end
	end
	window.windowTitle:setText(tr("Presets"))
	if state.mobile then
		-- (sized from the screen: a phone's UI can be 480 px tall, and the fixed 560 put the title bar with its close
		-- button above the screen; the list and the button column follow, the nine buttons 36-40 px)
		local root = rootWidget:getSize()
		local width, height = math.max(400, math.min(640, root.width - 8)), math.max(300, math.min(560, root.height - 8))
		window:setSize({ width = width, height = height })
		window.list:setSize({ width = math.min(380, width - 238), height = math.min(420, height - 118) })
		window.buttons:setHeight(math.min(460, height - 48))
		buttonHeight = math.max(36, math.min(40, math.floor((height - 48 - 8 * 5) / 9)))
		-- a finger-sized target over the small close button (as the wheel window's)
		local target = g_ui.createWidget("UIButton", window)
		target:setId("closeTarget")
		target:setSize({ width = 44, height = 40 })
		target:addAnchor(AnchorTop, "parent", AnchorTop)
		target:addAnchor(AnchorRight, "parent", AnchorRight)
		WheelUI.onTap(target, function()
			P.close()
		end)
	end
	-- the rows scroll (a finger drags them on a phone)
	window.rows = WheelUI.scrollList(window.list, 0)
	window.rows:getLayout():setSpacing(3)
	window.closeButton.onClick = function()
		if window and not window:isDestroyed() then
			window:destroy()
		end
		window = nil
	end
	selected = select
	refresh()
	window:show()
	window:raise()
	window:focus()
end

function P.close()
	if window and not window:isDestroyed() then
		window:destroy()
	end
	window = nil
end
