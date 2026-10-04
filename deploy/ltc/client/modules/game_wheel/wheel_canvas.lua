-- Lunaris Client: the Wheel of Destiny drawn from our own art (deploy/ltc/wheelart: wheel.php draws it, render.ps1
-- renders it), built as WHEEL-RESEARCH section 3 recommends: one plate picture with every slice empty; 36 slice
-- sprites cut from one sheet, turned into place and tinted with their domain's colour (a partly filled slice shows the
-- sprite filled to its share, in 16 steps true to the area); the lines on top; an outline and a glow per slice for its
-- state; the perk icons; each domain's corner (its revelation medallion with a progress ring, and its vessel); and one
-- hit layer that works out the slice from the angle and the radius. Drawing only: the window says what each slice
-- shows (wheel_view.lua).
--
-- Prototype facts (WHEEL-RESEARCH 7.3): positive degrees turn clockwise about the corner of the centre pixel (the
-- layout files place every sprite for that); parts are anchored to the holder's top left with margins (setRect takes
-- window coordinates); image setters do not repaint, so a batch of changes ends with one that does (opacity).

WheelCanvas = {}
WheelCanvas.__index = WheelCanvas

local ART = "/images/lunaris/wheel/"
local MODULE = "/modules/game_wheel/"
WheelCanvas.SIZES = { 523, 431, 361 }
local GEM_CELL = { [523] = 30, [431] = 30, [361] = 30 }

-- the domains' colours (Green, Red, Blue, Purple: top left, top right, bottom left, bottom right) in the look the owner
-- chose (Classic Stone, D57) and the colour-blind palette (Okabe-Ito), the same as the art script's
WheelCanvas.LOOKS = {
	a = { name = "Classic Stone", colours = { [0] = "#7cbf3a", "#c8365f", "#2a9fb8", "#9c45cf" } },
}
WheelCanvas.COLOUR_BLIND = { [0] = "#009e73", "#d55e00", "#56b4e9", "#cc79a7" }

-- highlight colours (the glow sprite): the selected slice, its twin (the other half of a spell's pair), a search hit,
-- the slices "Fill Path Here" would fill
local GLOW = { selected = "#fff2c4", twin = "#8fd8ff", search = "#ffd24a", path = "#ffffff" }
local EDGE_OPEN = "#f0d68a"

local geometryCache, iconCache = {}, nil

local function loadGeometry(size)
	if not geometryCache[size] then
		geometryCache[size] = dofile(MODULE .. "wheel_geometry_" .. size .. ".lua")
	end
	return geometryCache[size]
end

function WheelCanvas.icons()
	if not iconCache then
		iconCache = dofile(MODULE .. "wheel_icons.lua")
	end
	return iconCache
end

-- the biggest wheel that fits a height (the window's tab area)
function WheelCanvas.sizeFor(height)
	for _, size in ipairs(WheelCanvas.SIZES) do
		if size <= height then
			return size
		end
	end
	return WheelCanvas.SIZES[#WheelCanvas.SIZES]
end

local function rect(x, y, w, h)
	return { x = x, y = y, width = w, height = h }
end

local function clipRect(c)
	return rect(c[1], c[2], c[3], c[4])
end

-- a part of the wheel: anchored to the holder's top left, placed by its margins
local function layer(parent, x, y, w, h)
	local widget = g_ui.createWidget("UIWidget", parent)
	widget:setPhantom(true)
	widget:setFocusable(false)
	widget:addAnchor(AnchorTop, "parent", AnchorTop)
	widget:addAnchor(AnchorLeft, "parent", AnchorLeft)
	widget:setMarginTop(math.floor(y))
	widget:setMarginLeft(math.floor(x))
	widget:setSize({ width = w, height = h })
	return widget
end

-- a spell's icon in OTClient's spell sheet (by the spell's name), or nil
function WheelCanvas.spellClip(name)
	if not (SpellInfo and SpellInfo.Default) then
		return nil
	end
	local info = SpellInfo.Default[name]
	if not info then
		for _, spell in pairs(SpellInfo.Default) do
			if spell.name == name then
				info = spell
				break
			end
		end
	end
	if info and info.clientId and Spells and Spells.getImageClip then
		return Spells.getImageClip(info.clientId)
	end
	return nil
end

-- a spell's icon in OTClient's 20 px spell sheet (crisp at the wheel's inlay size), or nil
function WheelCanvas.spellClip20(name)
	if not (SpellInfo and SpellInfo.Default) then
		return nil
	end
	local info = SpellInfo.Default[name]
	if not info then
		for _, spell in pairs(SpellInfo.Default) do
			if spell.name == name then
				info = spell
				break
			end
		end
	end
	if info and info.clientId then
		return { x = info.clientId * 20, y = 0, width = 20, height = 20 }
	end
	return nil
end

-- shows an icon on a widget: { glyph = name } from our sheet, or { spell = name } from OTClient's spell sheet (a glyph
-- stands in when the spell has none); cell: the glyph sheet to use
function WheelCanvas.setIcon(widget, icon, cell)
	local icons = WheelCanvas.icons()
	local sheet = icons[cell] or icons[32]
	if icon and icon.spell then
		-- (small places use the 20 px sheet, crisp; larger ones the 32 px sheet)
		local small = cell <= 24
		local clip = small and WheelCanvas.spellClip20(icon.spell) or WheelCanvas.spellClip(icon.spell)
		if clip then
			widget:setImageSource(small and "/images/game/spells/spell-icons-20x20" or "/images/game/spells/spell-icons-32x32")
			widget:setImageClip(clip)
			widget:setVisible(true)
			return
		end
	end
	local name = icon and (icon.glyph or icon.fallback)
	local c = name and sheet.cells[name]
	if not c then
		widget:setVisible(false)
		return
	end
	widget:setImageSource(ART .. "icons_" .. cell)
	widget:setImageClip(clipRect(c))
	widget:setVisible(true)
end

-- a corner piece outside the wheel (the vessel socket in the Gem Atelier): always the 523 px art
function WheelCanvas.setDeco(widget, look, name)
	local g = loadGeometry(523)
	local c = g.deco.clips[name]
	widget:setImageSource(ART .. look .. "/deco_523")
	widget:setImageClip(clipRect(c))
end

-- a revealed gem's picture: the real wheel's own (each vocation's cut, drawn crisp: at exactly twice its size from a
-- 40 px box up, else at its own 32 px) when the build has it, else ours tinted with the domain's colour. (Its lesser and
-- regular gems fill only 10x11 and 10x14 of their 32 px: at their own size they looked like dots on the gem cards; at
-- twice, a greater gem's 48 px reach just past a 44 px box, which the card leaves free)
function WheelCanvas.setGemFor(widget, gem, vocation, colour, cell)
	if WheelCip.available() then
		local file, cut = WheelCip.gem(vocation, gem.domain, gem.quality)
		local scale = cell >= 40 and 2 or 1
		widget:setImageSmooth(cell < 32)
		widget:setImageSource(file)
		widget:setImageClip(cut)
		if cell >= 32 then
			local s = 32 * scale
			local o = math.floor((cell - s) / 2)
			widget:setImageRect({ x = o, y = o, width = s, height = s })
		end
		widget:setImageColor("#ffffff")
		widget:setVisible(true)
		return
	end
	WheelCanvas.setGem(widget, gem.quality, colour, cell)
end

-- a gem picture (quality 0-2) tinted with a colour
function WheelCanvas.setGem(widget, quality, colour, cell)
	local gems = WheelCanvas.icons().gems[cell]
	local name = ({ [0] = "lesser", "regular", "greater" })[quality] or "lesser"
	widget:setImageSource(ART .. "gems_" .. cell)
	widget:setImageClip(clipRect(gems.cells[name]))
	widget:setImageColor(colour)
	widget:setVisible(true)
end

-- ------------------------------------------------------------------------------------------- building
-- holder: an empty panel of size x size; look: "a", "b" or "c"; colourBlind: the colour-blind palette
function WheelCanvas.new(holder, size, look, colourBlind)
	local self = setmetatable({}, WheelCanvas)
	self.holder = holder
	self.size = size
	self.look = look
	self.g = loadGeometry(size)
	self.colours = colourBlind and WheelCanvas.COLOUR_BLIND or WheelCanvas.LOOKS[look].colours
	self.badgeSize = size >= 500 and 10 or (size >= 400 and 9 or 8)
	self.slots = {}
	self.corners = {}
	self.callbacks = {}
	holder:setSize({ width = size, height = size })
	holder:destroyChildren()
	self:build(colourBlind)
	return self
end

function WheelCanvas:build(colourBlind)
	local g, holder, S = self.g, self.holder, self.size
	local dir = ART .. self.look .. "/"
	local sheet = dir .. "sheet_" .. S
	self.base = layer(holder, 0, 0, S, S)
	self.base:setImageSource(dir .. (colourBlind and "base_cb_" or "base_") .. S)
	-- the fills (one per slice; hidden while empty)
	for id = 1, 36 do
		local slot = g.slots[id]
		local ring = g.rings[slot.ring]
		local fill = layer(holder, slot.rect[1], slot.rect[2], slot.rect[3], slot.rect[4])
		fill:setImageSmooth(true) -- (turned sprites: smooth sampling, set before the source; the sheet is ours alone)
		fill:setImageSource(sheet)
		fill:setImageClip(clipRect(ring.clips.fill16))
		fill:setRotation(slot.angle)
		fill:setVisible(false)
		self.slots[id] = { fill = fill, geo = slot, ring = ring }
	end
	self.lines = layer(holder, 0, 0, S, S)
	self.lines:setImageSource(dir .. "lines_" .. S)
	-- outlines and glows above the lines
	for id = 1, 36 do
		local s = self.slots[id]
		local r = s.geo.rect
		s.edge = layer(holder, r[1], r[2], r[3], r[4])
		s.edge:setImageSmooth(true)
		s.edge:setImageSource(sheet)
		s.edge:setImageClip(clipRect(s.ring.clips.edge))
		s.edge:setRotation(s.geo.angle)
		s.edge:setVisible(false)
		s.glow = layer(holder, r[1], r[2], r[3], r[4])
		s.glow:setImageSmooth(true)
		s.glow:setImageSource(sheet)
		s.glow:setImageClip(clipRect(s.ring.clips.glow))
		s.glow:setRotation(s.geo.angle)
		s.glow:setVisible(false)
	end
	-- the perk icons in their round inlays, upright at each slice's centre point: a spell's square icon under an open
	-- inlay (its corners hidden), our glyph over a closed one (a dark window behind it)
	local d = g.deco
	local decoSheetPath = dir .. "deco_" .. S
	self.cip = WheelCip.available()
	if self.cip then
		-- the real wheel's icons (owner D56): the perk's round icon, its dedication badge, a spell's augment marker
		local size = S >= 500 and 30 or (S >= 400 and 25 or 21)
		local badge = S >= 500 and 16 or (S >= 400 and 13 or 11)
		local aug = S >= 500 and 11 or (S >= 400 and 9 or 8)
		self.cipSizes = { icon = size, badge = badge, aug = aug }
		for id = 1, 36 do
			local s = self.slots[id]
			local ix, iy = s.geo.icon[1], s.geo.icon[2]
			s.cip = layer(holder, ix - size / 2, iy - size / 2, size, size)
			s.cip:setVisible(false)
			s.cipBadge = layer(holder, ix - 0.42 * size - badge / 2, iy + 0.34 * size - badge / 2, badge, badge)
			s.cipBadge:setVisible(false)
			s.cipAug = layer(holder, ix + 0.40 * size - aug / 2, iy + 0.38 * size - aug / 2, aug, aug)
			s.cipAug:setVisible(false)
		end
	end
	for id = 1, self.cip and 0 or 36 do
		local s = self.slots[id]
		local ix, iy = s.geo.icon[1], s.geo.icon[2]
		s.spell = layer(holder, ix - d.inlaySpell / 2, iy - d.inlaySpell / 2, d.inlaySpell, d.inlaySpell)
		s.spell:setImageSmooth(true)
		s.spell:setVisible(false)
		s.inlay = layer(holder, ix - d.inlay / 2, iy - d.inlay / 2, d.inlay, d.inlay)
		s.inlay:setImageSource(decoSheetPath)
		s.inlay:setVisible(false)
		s.icon = layer(holder, ix - d.inlayGlyph / 2, iy - d.inlayGlyph / 2, d.inlayGlyph, d.inlayGlyph)
		s.icon:setVisible(false)
		-- what each point gives (the dedication), as tiny badges at the inlay's lower left
		local b = self.badgeSize
		s.badges = {}
		for i, at in ipairs({ { -0.42, 0.30 }, { -0.10, 0.47 } }) do
			local badge = layer(holder, ix + at[1] * d.inlay - b / 2, iy + at[2] * d.inlay - b / 2, b, b)
			badge:setImageSource(ART .. "badges_" .. b)
			badge:setVisible(false)
			s.badges[i] = badge
		end
	end
	-- each domain's corner: the progress ring, the medallion with the revelation perk's icon and the stage, the vessel
	local deco = g.deco
	local decoSheet = dir .. "deco_" .. S
	for domain = 0, 3 do
		local at = deco.corners[domain]
		local c = {}
		local mx, my = at.medallion[1], at.medallion[2]
		c.ring = layer(holder, mx - deco.ring / 2, my - deco.ring / 2, deco.ring, deco.ring)
		c.ring:setImageSource(decoSheet)
		c.ring:setImageClip(clipRect(deco.clips.ring0))
		c.ring:setImageColor(self.colours[domain])
		c.medallion = layer(holder, mx - deco.medallion / 2, my - deco.medallion / 2, deco.medallion, deco.medallion)
		c.medallion:setImageSource(decoSheet)
		c.medallion:setImageClip(clipRect(deco.clips.medallion))
		-- the perk's icon, then the frame over it (a round window: a spell icon's corners hidden)
		local iconSize = deco.medallionIcon
		c.icon = layer(holder, mx - iconSize / 2, my - iconSize / 2, iconSize, iconSize)
		c.icon:setImageSmooth(true)
		c.icon:setVisible(false)
		c.frame = layer(holder, mx - deco.medallion / 2, my - deco.medallion / 2, deco.medallion, deco.medallion)
		c.frame:setImageSource(decoSheet)
		c.frame:setImageClip(clipRect(deco.clips.medallionFrame))
		-- the stage as three pips beside the medallion (below it at the top, above it at the bottom; in words in the summary)
		c.pips = {}
		local pipY = domain <= 1 and (my + deco.ring / 2 - 2) or (my - deco.ring / 2 - 6)
		for i = 1, 3 do
			local pip = layer(holder, mx - 17 + (i - 1) * 13, pipY, 8, 8)
			pip:setBackgroundColor("#1a2148")
			pip:setBorderWidth(1)
			pip:setBorderColor("#c9a85a")
			pip:setRotation(45)
			c.pips[i] = pip
		end
		local sx, sy = at.socket[1], at.socket[2]
		c.socket = layer(holder, sx - deco.socket / 2, sy - deco.socket / 2, deco.socket, deco.socket)
		c.socket:setImageSource(decoSheet)
		c.socket:setImageClip(clipRect(deco.clips.socket))
		local gemSize = math.floor(deco.socket * 0.72)
		c.gem = layer(holder, sx - gemSize / 2, sy - gemSize / 2, gemSize, gemSize)
		c.gem:setVisible(false)
		c.medallionAt = { mx, my }
		c.socketAt = { sx, sy }
		self.corners[domain] = c
	end
	-- the hub: the points still to spend, over the moon; a smaller size when a long number would not fit the moon
	self.hub = g_ui.createWidget("WheelHubLabel", holder)
	self.hubSmall = g_ui.createWidget("WheelHubLabelSmall", holder)
	self.hubTiny = g_ui.createWidget("WheelHubLabelTiny", holder)
	for _, label in ipairs({ self.hub, self.hubSmall, self.hubTiny }) do
		label:setSize({ width = g.hub * 2, height = g.hub * 2 })
		label:setMarginTop(math.floor(g.centre - g.hub))
		label:setMarginLeft(math.floor(g.centre - g.hub))
	end
	self.hubSmall:setVisible(false)
	self.hubTiny:setVisible(false)
	-- the hit layer: everything the mouse or a finger does on the wheel
	self.hit = g_ui.createWidget("UIWidget", holder)
	self.hit:addAnchor(AnchorTop, "parent", AnchorTop)
	self.hit:addAnchor(AnchorLeft, "parent", AnchorLeft)
	self.hit:setSize({ width = S, height = S })
	self.hit:setFocusable(false)
	self:connectInput()
end

function WheelCanvas:destroy()
	if self.holder and not self.holder:isDestroyed() then
		self.holder:destroyChildren()
	end
	self.slots, self.corners = {}, {}
end

-- image setters do not repaint: one that does, at the end of a batch
function WheelCanvas:nudge()
	self.flip = not self.flip
	self.base:setOpacity(self.flip and 1 or 0.999)
end

-- ------------------------------------------------------------------------------------------- what a slice shows
-- view: { points, max, domain, open (may take points), icon = { glyph | spell }, iconOn (the perk works now),
--   badges = { stat names } (what each point gives), highlight = nil | "selected" | "twin" | "search" | "path", hover }
function WheelCanvas:setSlot(id, view)
	local s = self.slots[id]
	if not s then
		return
	end
	local colour = self.colours[view.domain] or "#ffffff"
	local points, max = view.points or 0, view.max or 1
	if points <= 0 then
		s.fill:setVisible(false)
	else
		local level = 16
		if points < max then
			level = math.max(1, math.min(15, math.floor(points / max * 16 + 0.5)))
		end
		s.fill:setImageClip(clipRect(s.ring.clips["fill" .. level]))
		s.fill:setImageColor(colour)
		s.fill:setVisible(true)
	end
	-- the outline: white under the pointer, gold where points can go
	if view.hover then
		s.edge:setImageColor("#ffffff")
		s.edge:setOpacity(0.95)
		s.edge:setVisible(true)
	elseif view.open and points < max then
		s.edge:setImageColor(EDGE_OPEN)
		s.edge:setOpacity(0.6)
		s.edge:setVisible(true)
	else
		s.edge:setVisible(false)
	end
	if view.highlight and GLOW[view.highlight] then
		s.glow:setImageColor(GLOW[view.highlight])
		s.glow:setOpacity(view.highlight == "selected" and 1 or 0.85)
		s.glow:setVisible(true)
	else
		s.glow:setVisible(false)
	end
	if self.cip then
		local z = self.cipSizes
		local file, cut = nil, nil
		if view.perk then
			file, cut = WheelCip.slice(view.perk)
		end
		if file then
			WheelCip.show(s.cip, file, cut, z.icon)
			s.cip:setOpacity(view.iconOn and 1 or 0.72)
		else
			s.cip:setVisible(false)
		end
		local bfile, bcut = WheelCip.dedication(view.perPoint)
		if bfile then
			WheelCip.show(s.cipBadge, bfile, bcut, z.badge)
		else
			s.cipBadge:setVisible(false)
		end
		if view.augment then
			local name = view.augment >= 2 and "icon-augmentation2-active" or (view.augment == 1 and "icon-augmentation1-active" or "icon-augmentation1-inactive")
			s.cipAug:setImageSmooth(z.aug ~= 11)
			s.cipAug:setImageSource(WheelCip.file(name))
			s.cipAug:setVisible(true)
		else
			s.cipAug:setVisible(false)
		end
		return
	end
	local d = self.g.deco
	local clip = view.icon and view.icon.spell and WheelCanvas.spellClip20(view.icon.spell)
	local on = view.iconOn and "On" or ""
	if clip then
		s.spell:setImageSource("/images/game/spells/spell-icons-20x20")
		s.spell:setImageClip(clip)
		s.spell:setOpacity(view.iconOn and 1 or 0.5)
		s.spell:setVisible(true)
		s.inlay:setImageClip(clipRect(d.clips["inlayOpen" .. on]))
		s.inlay:setVisible(true)
		s.icon:setVisible(false)
	elseif view.icon then
		-- our painted orb (a dark sign in a glowing aura, as the real wheel's icons) under the same open inlay
		local orbs = WheelCanvas.icons().orbs[d.inlaySpell]
		local cell = orbs and orbs.cells[view.icon.glyph or view.icon.fallback]
		if cell then
			s.spell:setImageSource(ART .. "orbs_" .. d.inlaySpell)
			s.spell:setImageClip(clipRect(cell))
			s.spell:setOpacity(view.iconOn and 1 or 0.5)
			s.spell:setVisible(true)
			s.inlay:setImageClip(clipRect(d.clips["inlayOpen" .. on]))
			s.icon:setVisible(false)
		else
			s.spell:setVisible(false)
			s.inlay:setImageClip(clipRect(d.clips["inlayClosed" .. on]))
			WheelCanvas.setIcon(s.icon, { glyph = view.icon.glyph or view.icon.fallback }, d.inlayGlyph)
			s.icon:setOpacity(view.iconOn and 1 or 0.5)
		end
		s.inlay:setVisible(true)
	else
		s.spell:setVisible(false)
		s.inlay:setVisible(false)
		s.icon:setVisible(false)
	end
	local badges = WheelCanvas.icons().badges[self.badgeSize]
	for i, badge in ipairs(s.badges) do
		local stat = view.badges and view.badges[i]
		local cell = stat and badges and badges.cells[stat]
		if cell then
			badge:setImageClip(clipRect(cell))
			badge:setOpacity(points > 0 and 1 or 0.7)
			badge:setVisible(true)
		else
			badge:setVisible(false)
		end
	end
end

-- a corner: { stage 0-3 (the pips), progress 0-1 (the ring, to the next stage), icon = { glyph | spell },
--   gem = { quality } or nil, resonance 0-3 }
function WheelCanvas:setCorner(domain, view)
	local c = self.corners[domain]
	if not c then
		return
	end
	local frame = math.max(0, math.min(24, math.floor((view.progress or 0) * 24 + 0.5)))
	if (view.stage or 0) >= 3 then
		frame = 24
	end
	c.ring:setImageClip(clipRect(self.g.deco.clips["ring" .. frame]))
	local rfile, rcut = nil, nil
	if self.cip and view.revelation then
		rfile, rcut = WheelCip.revelation(view.revelation)
	end
	if rfile then
		local size = self.size >= 500 and 34 or (self.size >= 400 and 28 or 24)
		local mx, my = c.medallionAt[1], c.medallionAt[2]
		c.icon:setMarginLeft(math.floor(mx - size / 2))
		c.icon:setMarginTop(math.floor(my - size / 2))
		WheelCip.show(c.icon, rfile, rcut, size)
		c.icon:setOpacity((view.stage or 0) > 0 and 1 or 0.6)
		c.frame:setVisible(false)
	elseif view.icon then
		-- a spell's own icon, or our painted orb (as on the slices)
		local size = self.g.deco.medallionIcon
		local orbs = WheelCanvas.icons().orbs[size]
		local cell = not (view.icon.spell and WheelCanvas.spellClip(view.icon.spell)) and orbs and orbs.cells[view.icon.glyph or view.icon.fallback]
		if cell then
			c.icon:setImageSource(ART .. "orbs_" .. size)
			c.icon:setImageClip(clipRect(cell))
			c.icon:setVisible(true)
		else
			WheelCanvas.setIcon(c.icon, view.icon, size)
		end
		c.icon:setOpacity((view.stage or 0) > 0 and 1 or 0.4)
	else
		c.icon:setVisible(false)
	end
	for i = 1, 3 do
		c.pips[i]:setBackgroundColor(i <= (view.stage or 0) and "#f0d68a" or "#1a2148")
	end
	if view.gem then
		WheelCanvas.setGem(c.gem, view.gem.quality, self.colours[domain], GEM_CELL[self.size] or 30)
		c.gem:setOpacity((view.resonance or 0) > 0 and 1 or 0.55)
	else
		c.gem:setVisible(false)
	end
end

-- a number in thousands ("1,234" -> "1.2k", "12,345" -> "12k"), or the text as it is
local function compact(text)
	local n = tonumber((text:gsub(",", "")))
	if not n or math.abs(n) < 1000 then
		return text
	end
	local k = n / 1000
	return (math.abs(k) < 10 and string.format("%.1f", k):gsub("%.0$", "") or string.format("%d", k >= 0 and math.floor(k) or -math.floor(-k))) .. "k"
end

-- the number always stays inside the moon's gold ring: 20 px while it fits with room to spare, else 15 px, then
-- without its commas, then in thousands, then the same at 12 px (only very large numbers, or the smallest wheel)
function WheelCanvas:setHub(text)
	text = text or ""
	local room = self.hub:getWidth()
	local tries = { { self.hub, text, 14 } }
	for _, label in ipairs({ self.hubSmall, self.hubTiny }) do
		for _, form in ipairs({ text, (text:gsub(",", "")), compact(text) }) do
			tries[#tries + 1] = { label, form, 10 }
		end
	end
	local pick = tries[#tries]
	for _, try in ipairs(tries) do
		try[1]:setText(try[2])
		if try[1]:getTextSize().width <= room - try[3] then
			pick = try
			break
		end
	end
	for _, label in ipairs({ self.hub, self.hubSmall, self.hubTiny }) do
		label:setText(label == pick[1] and pick[2] or "")
		label:setVisible(label == pick[1])
	end
end

function WheelCanvas:colour(domain)
	return self.colours[domain]
end

-- ------------------------------------------------------------------------------------------- input
-- what is at a point of the wheel (holder coordinates): { kind = "slot", id } | { kind = "medallion" | "socket",
-- domain } | { kind = "hub" } | nil
function WheelCanvas:pick(x, y)
	local g = self.g
	local dx, dy = x - g.centre, y - g.centre
	local r = math.sqrt(dx * dx + dy * dy)
	if r < g.hub then
		return { kind = "hub" }
	end
	if r < g.rings[4].outer then
		local ring = math.floor((r - g.hub) / g.ringWidth)
		local angle = math.deg(math.atan2(dx, -dy)) % 360
		for id = 1, 36 do
			local slot = g.slots[id]
			if slot.ring == ring then
				local from, to = slot.from % 360, slot.to % 360
				if to == 0 then
					to = 360
				end
				if angle >= from and angle < to then
					return { kind = "slot", id = id }
				end
			end
		end
	end
	-- (in drawing order, the top first: the vessel's socket is drawn over the edge of the medallion's progress ring, and
	-- a tap on that edge of the socket opened the summary instead of the Gem Atelier)
	local deco = g.deco
	for domain = 0, 3 do
		local c = self.corners[domain]
		if c then
			local sx, sy = c.socketAt[1], c.socketAt[2]
			if (x - sx) ^ 2 + (y - sy) ^ 2 <= (deco.socket / 2 + 2) ^ 2 then
				return { kind = "socket", domain = domain }
			end
			local mx, my = c.medallionAt[1], c.medallionAt[2]
			if (x - mx) ^ 2 + (y - my) ^ 2 <= (deco.ring / 2) ^ 2 then
				return { kind = "medallion", domain = domain }
			end
		end
	end
	return nil
end

local function same(a, b)
	if a == nil or b == nil then
		return a == b
	end
	return a.kind == b.kind and a.id == b.id and a.domain == b.domain
end

-- callbacks: onSelect(target), onAlternate(target) (right click, or a long press on a phone), onHover(target, pos),
-- onScroll(target, up). Actions happen on release, with our own record of the press: after a long press Android
-- leaves the pressed widget set and fires onClick twice (WHEEL-RESEARCH 7.3).
function WheelCanvas:on(callbacks)
	self.callbacks = callbacks
end

function WheelCanvas:connectInput()
	local hit = self.hit
	local function localPoint(pos)
		local at = hit:getPosition()
		return pos.x - at.x, pos.y - at.y
	end
	hit.onMousePress = function(_, pos, button)
		local x, y = localPoint(pos)
		self.press = { target = self:pick(x, y), button = button }
		return true
	end
	hit.onMouseRelease = function(_, pos, button)
		local press = self.press
		self.press = nil
		if not press then
			return false
		end
		local x, y = localPoint(pos)
		local target = self:pick(x, y)
		if not target then
			return true
		end
		-- (a long press on a phone comes back as a right release whatever the press was)
		if button == MouseRightButton then
			signalcall(self.callbacks.onAlternate, target)
		elseif same(target, press.target) then
			signalcall(self.callbacks.onSelect, target)
		end
		return true
	end
	hit.onMouseMove = function(_, pos)
		local x, y = localPoint(pos)
		local target = self:pick(x, y)
		if not same(target, self.hovered) then
			self.hovered = target
			signalcall(self.callbacks.onHover, target, pos)
		elseif target and self.callbacks.onHoverMove then
			self.callbacks.onHoverMove(target, pos)
		end
		return false
	end
	hit.onHoverChange = function(_, hovered)
		if not hovered and self.hovered then
			self.hovered = nil
			signalcall(self.callbacks.onHover, nil)
		end
	end
	hit.onMouseWheel = function(_, pos, direction)
		local x, y = localPoint(pos)
		local target = self:pick(x, y)
		if target and target.kind == "slot" then
			signalcall(self.callbacks.onScroll, target, direction == MouseWheelUp)
			return true
		end
		return false
	end
end
