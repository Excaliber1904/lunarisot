-- Lunaris Client: small helpers the Wheel of Destiny's tabs share (wheel chat, D52): lines of text pre-wrapped to a
-- width (OTClient's own word wrap lets the last word run past the box and cuts it), card headings, label/value pairs,
-- chips, our own tooltip card (the corelib one shows text only and runs off the screen at a HUD scale over 1), the
-- question window, and lists that scroll by finger too (the scroll area takes only the mouse wheel).

WheelUI = {}
local U = WheelUI

-- ------------------------------------------------------------------------------------------- text
local measurer

local function textWidth(text, style)
	if not measurer or measurer:isDestroyed() then
		measurer = g_ui.createWidget("WheelLine", rootWidget)
		measurer:setVisible(false)
		measurer:setId("wheelTextMeasurer")
	end
	if measurer.styleUsed ~= style then
		measurer:setStyle(style or "WheelLine")
		measurer:setVisible(false)
		measurer.styleUsed = style
	end
	measurer:setText(text)
	return measurer:getTextSize().width
end

-- text cut into lines no wider than width (words kept whole; a word wider than the line stays on its own line)
function U.wrap(text, width, style)
	local out = {}
	for paragraph in (tostring(text) .. "\n"):gmatch("(.-)\n") do
		local line = ""
		for word in paragraph:gmatch("%S+") do
			local try = line == "" and word or (line .. " " .. word)
			if line ~= "" and textWidth(try, style) > width then
				out[#out + 1] = line
				line = word
			else
				line = try
			end
		end
		out[#out + 1] = line
	end
	return out
end

-- a line cut to a width with "..." (the whole text goes in the widget's tooltip)
function U.fit(text, width, style)
	if textWidth(text, style) <= width then
		return text, false
	end
	local s = text
	while #s > 1 and textWidth(s .. "...", style) > width do
		s = s:sub(1, -2)
	end
	return (s:gsub("%s+$", "")) .. "...", true
end

-- adds wrapped lines to a panel with a vertical layout; returns the widgets. width: the line width (a panel's own
-- width is not known yet while a window is being built)
function U.lines(panel, text, style, colour, width)
	width = width or (panel:getWidth() - panel:getPaddingLeft() - panel:getPaddingRight())
	local made = {}
	for _, line in ipairs(U.wrap(text, math.max(40, width), style)) do
		local label = g_ui.createWidget(style or "WheelLine", panel)
		label:setText(line)
		if colour then
			label:setColor(colour)
		end
		made[#made + 1] = label
	end
	return made
end

function U.title(panel, text)
	local label = g_ui.createWidget("WheelCardTitle", panel)
	label:setText(text)
	return label
end

function U.pair(panel, key, value, colour)
	local row = g_ui.createWidget("WheelPair", panel)
	row.key:setText(key)
	row.value:setText(value)
	if colour then
		row.value:setColor(colour)
	end
	return row
end

function U.gap(panel, height)
	local w = g_ui.createWidget("UIWidget", panel)
	w:setPhantom(true)
	w:setHeight(height or 4)
	return w
end

function U.rule(panel)
	local line = g_ui.createWidget("LunarisLine", panel)
	return line
end

-- a row of chips, one chosen; choices: { { id, text } }; onPick(id)
function U.chips(parent, choices, current, onPick, height)
	local row = g_ui.createWidget("UIWidget", parent)
	row:setPhantom(true)
	row:setHeight(height or 24)
	row:setLayout(UIHorizontalLayout.create(row))
	row:getLayout():setSpacing(4)
	row.buttons = {}
	for _, choice in ipairs(choices) do
		local chip = g_ui.createWidget("WheelChip", row)
		chip:setText(choice[2])
		chip:setHeight(height or 24)
		chip:setWidth(chip:getTextSize().width + 20)
		chip:setChecked(choice[1] == current)
		chip.choice = choice[1]
		U.onTap(chip, function()
			for _, other in ipairs(row.buttons) do
				other:setChecked(other == chip)
			end
			onPick(choice[1])
		end)
		row.buttons[#row.buttons + 1] = chip
	end
	return row
end

function U.setChip(row, id)
	for _, chip in ipairs(row.buttons or {}) do
		chip:setChecked(chip.choice == id)
	end
end

-- a tap or click acts on release, with our own record of the press (after a long press Android fires onClick twice).
-- Never at the end of a finger drag that scrolled the list it sits in: the list takes that release (the list moves
-- with the finger, so the drag ended on the row it started on, and picked it)
function U.onTap(widget, fn)
	widget.onMousePress = function(self, _, button)
		if button == MouseLeftButton then
			self.tapArmed = true
		end
		return false
	end
	widget.onMouseRelease = function(self, pos, button)
		local armed = self.tapArmed
		self.tapArmed = false
		local parent = self:getParent()
		while parent do
			if parent.dragging then
				return false
			end
			parent = parent:getParent()
		end
		if armed and button == MouseLeftButton and self:containsPoint(pos) and self:isEnabled() then
			fn(self)
			return true
		end
		return false
	end
end

-- hold to repeat (the step buttons): fn(widget) on release of a short press, and again and again while held
function U.onHold(widget, fn)
	widget.onMousePress = function(self, _, button)
		if button ~= MouseLeftButton or not self:isEnabled() then
			return false
		end
		self.holdCount = 0
		local function tick(delay)
			self.holdEvent = scheduleEvent(function()
				if self:isDestroyed() or not self:isPressed() then
					self.holdEvent = nil
					return
				end
				self.holdCount = self.holdCount + 1
				fn(self)
				tick(self.holdCount < 6 and 120 or 50)
			end, delay)
		end
		tick(450)
		return false
	end
	widget.onMouseRelease = function(self, pos, button)
		if self.holdEvent then
			removeEvent(self.holdEvent)
			self.holdEvent = nil
		end
		if button == MouseLeftButton and (self.holdCount or 0) == 0 and self:containsPoint(pos) and self:isEnabled() then
			fn(self)
		end
		self.holdCount = 0
		return false
	end
end

-- ------------------------------------------------------------------------------------------- our tooltip card
local card

-- lines: { text | { text, colour, style } }; pos: the pointer (root coordinates); the card stays inside the screen
function U.showCard(lines, pos)
	if not card or card:isDestroyed() then
		card = g_ui.createWidget("WheelTooltip", rootWidget)
		card:setId("wheelTooltip")
	end
	card:destroyChildren()
	local width = 0
	for _, line in ipairs(lines) do
		local text, colour, style = line, nil, "WheelLine"
		if type(line) == "table" then
			text, colour, style = line[1], line[2], line[3] or "WheelLine"
		end
		for _, part in ipairs(U.wrap(text, 260, style)) do
			local label = g_ui.createWidget(style, card)
			label:setText(part)
			if colour then
				label:setColor(colour)
			end
			width = math.max(width, label:getTextSize().width)
		end
	end
	card:setWidth(width + card:getPaddingLeft() + card:getPaddingRight() + 2)
	card:raise()
	card:setVisible(true)
	U.moveCard(pos)
end

function U.moveCard(pos)
	if not card or card:isDestroyed() or not card:isVisible() or not pos then
		return
	end
	local root = rootWidget:getSize()
	local w, h = card:getWidth(), card:getHeight()
	local x, y = pos.x + 18, pos.y + 18
	if x + w > root.width - 4 then
		x = pos.x - w - 12
	end
	if y + h > root.height - 4 then
		y = root.height - h - 4
	end
	card:setPosition({ x = math.max(4, x), y = math.max(4, y) })
end

function U.hideCard()
	if card and not card:isDestroyed() then
		card:setVisible(false)
	end
end

function U.cardShown()
	return card ~= nil and not card:isDestroyed() and card:isVisible()
end

-- ------------------------------------------------------------------------------------------- a question
-- a dark veil over the screen behind one of the wheel's small windows (the windows are nearly opaque, and the wheel's
-- bright art showed faintly through them); the caller destroys it with its window
function U.veil()
	local veil = g_ui.createWidget("WheelVeil", rootWidget)
	veil:raise()
	return veil
end

-- the wheel's small windows that are open (questions, the presets' names and codes): they close with the wheel's window
-- and at logout (they stayed over the character list, and their buttons acted on a wheel that was gone)
local dialogs = {}

function U.track(window)
	local open = {}
	for _, w in ipairs(dialogs) do
		if not w:isDestroyed() and w ~= window then
			open[#open + 1] = w
		end
	end
	open[#open + 1] = window
	dialogs = open
end

function U.closeAll()
	local list = dialogs
	dialogs = {}
	for _, w in ipairs(list) do
		-- (its own onDestroy takes its veil away)
		if not w:isDestroyed() then
			w:unlock()
			w:destroy()
		end
	end
end

-- texts: lines; okText; onOk(); the window is modal over the wheel's
function U.confirm(title, texts, okText, onOk, cancelText)
	local veil = U.veil()
	local window = g_ui.createWidget("WheelConfirmWindow", rootWidget)
	U.track(window)
	window.windowTitle:setText(title)
	for _, text in ipairs(texts) do
		U.lines(window.lines, text, "WheelLine", nil, window:getWidth() - 36)
	end
	window.ok:setText(okText)
	window.cancel:setText(cancelText or tr("Cancel"))
	local function close()
		if not window:isDestroyed() then
			window:unlock()
			window:destroy()
		end
		if not veil:isDestroyed() then
			veil:destroy()
		end
	end
	window.onDestroy = close -- (also when something else closes it)
	window.closeButton.onClick = close
	window.cancel.onClick = close
	window.ok.onClick = function()
		close()
		onOk()
	end
	window:show()
	window:raise()
	window:focus()
	window:lock()
	return window
end

-- ------------------------------------------------------------------------------------------- a scrolling list
-- a scroll area with its slim bar inside a panel (below `top` px); also scrolls by a finger drag, and a drag never
-- counts as a tap on what it started on
function U.scrollList(parent, top)
	local area = g_ui.createWidget("WheelScrollArea", parent)
	area:addAnchor(AnchorTop, "parent", AnchorTop)
	area:addAnchor(AnchorLeft, "parent", AnchorLeft)
	area:addAnchor(AnchorRight, "parent", AnchorRight)
	area:addAnchor(AnchorBottom, "parent", AnchorBottom)
	area:setMarginTop(top)
	area:setMarginRight(10)
	local bar = g_ui.createWidget("WheelScrollBar", parent)
	bar:addAnchor(AnchorTop, "parent", AnchorTop)
	bar:addAnchor(AnchorRight, "parent", AnchorRight)
	bar:addAnchor(AnchorBottom, "parent", AnchorBottom)
	bar:setMarginTop(top)
	area:setVerticalScrollBar(bar)
	-- (shown only while there is something to scroll: hidden from the start, then after every change of the content's
	-- height; it stayed shown over a short list)
	bar:setVisible(false)
	area.onScrollHeightChange = function()
		bar:setVisible(bar:getMaximum() > 0)
	end
	-- finger drag
	area.onMousePress = function(self, pos, button)
		if button == MouseLeftButton then
			-- (a new press starts afresh: a drag that ended outside the list never had its release here)
			self.dragFrom, self.dragging = { y = pos.y, value = bar:getValue() }, false
		end
		return false
	end
	area.onMouseMove = function(self, pos)
		if self.dragFrom then
			local dy = pos.y - self.dragFrom.y
			if math.abs(dy) > 6 then
				self.dragging = true
			end
			if self.dragging then
				bar:setValue(self.dragFrom.value - dy)
			end
		end
		return false
	end
	area.onMouseRelease = function(self)
		local dragged = self.dragging
		self.dragFrom, self.dragging = nil, false
		return dragged == true
	end
	return area, bar
end
