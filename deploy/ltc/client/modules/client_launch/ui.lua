-- LunarisOT's framed look, the shared part (client launch chat, 2026-10-04; the owner's picks D67, D68 and "make sure
-- things are readable ... symmetrical ... crisp"): which of the four sizes a window gets, the fonts of each kind of
-- text, measuring and wrapping text, and where the launch painting and its moon are in the window. The launch screens
-- use it now, the login screen and the character list later (D68). The parts' pictures and styles:
-- deploy/ltc/uiart/render.ps1 (data/images/lunaris/ui, data/styles/42-lunaris-ui.otui, ui_steps.lua).

LunarisUi = {}
local U = LunarisUi

-- the launch painting (data/images/launch.png) and its moon, measured on the picture
U.ART_W, U.ART_H = 2560, 1440
U.MOON_Y, U.MOON_R = 371, 312

-- each kind of text: its font, its size at S (the 1280 x 800 layout; scaled with the size step) and its colour. The
-- buttons', the pill's and the band's sizes are the styles' own (deploy/ltc/uiart/render.ps1 rounds them the same way)
U.TEXT = {
	button = { font = 'lato-bold', size = 15, color = '#f6ecd0' },
	pill = { font = 'marcellus-sc', size = 21, color = '#f6ecd0' },
	band = { font = 'marcellus-sc', size = 19, color = '#f6ecd0' },
	heading = { font = 'marcellus-sc', size = 20, color = '#f0d68a' },
	subheading = { font = 'marcellus-sc', size = 18, color = '#f0d68a' },
	smallheading = { font = 'marcellus-sc', size = 16, color = '#f0d68a' },
	link = { font = 'lato-bold', size = 13, color = '#f0d68a' },
	name = { font = 'lato-bold', size = 16, color = '#f6ecd0' },
	date = { font = 'lato-bold', size = 12, color = '#a9b2d6' },
	body = { font = 'lato-bold', size = 14, color = '#dfe4f6' },
	status = { font = 'lato-bold', size = 14, color = '#e4e8f6' },
	label = { font = 'lato-bold', size = 13, color = '#c9d3e3' },
	note = { font = 'lato-bold', size = 12, color = '#a9b2d6' },
}

-- a UTF-8 text (the release notes' JSON) in the client's Latin-1: OTClient draws one byte per letter, so "«" in UTF-8
-- showed as "Â«". The usual typographic quotes and dashes become plain ones; any other letter past Latin-1 a "?"
local PLAIN = { [0x2018] = "'", [0x2019] = "'", [0x201C] = '"', [0x201D] = '"', [0x2013] = '-', [0x2014] = '-', [0x2026] = '...' }
local function continuation(byte)
	return byte and byte >= 0x80 and byte <= 0xBF
end
function U.latin1(text)
	text = tostring(text or '')
	if not text:find('[\128-\255]') then
		return text
	end
	local out, i, n = {}, 1, #text
	while i <= n do
		local a, b, c, d = text:byte(i, i + 3)
		local code, length = nil, 1
		if a < 0x80 then
			code = a
		elseif a >= 0xC2 and a <= 0xDF and continuation(b) then
			code, length = (a - 0xC0) * 64 + (b - 0x80), 2
		elseif a >= 0xE0 and a <= 0xEF and continuation(b) and continuation(c) then
			code, length = (a - 0xE0) * 4096 + (b - 0x80) * 64 + (c - 0x80), 3
		elseif a >= 0xF0 and a <= 0xF4 and continuation(b) and continuation(c) and continuation(d) then
			code, length = 0x10000, 4
		end
		if code and code < 256 then
			out[#out + 1] = string.char(code)
		else
			out[#out + 1] = (code and PLAIN[code]) or '?'
		end
		i = i + length
	end
	return table.concat(out)
end

-- the size step for a window: the largest whose 1280 x 800 layout, scaled, still fits (S at the smallest)
function U.pickStep(w, h)
	local fit = math.min(w / 1280, h / 800)
	local chosen = LunarisUiSteps[1]
	for _, step in ipairs(LunarisUiSteps) do
		if fit >= step.u then
			chosen = step
		end
	end
	return chosen
end

-- a length of the S layout at this step, in whole pixels
function U.px(step, value)
	return math.floor(value * step.u + 0.5)
end

-- the font and colour of a kind of text
function U.setText(widget, kind, step)
	local t = U.TEXT[kind]
	widget:setTTFFont(t.font, U.px(step, t.size))
	widget:setColor(t.color)
end

-- the size of a text in a kind's font (a hidden label measures it: the client draws it the same way)
local measurer
local function measuring(kind, step)
	if not measurer or measurer:isDestroyed() then
		measurer = g_ui.createWidget('UILabel', rootWidget)
		measurer:setVisible(false)
		measurer:setTextAutoResize(true)
	end
	local t = U.TEXT[kind]
	measurer:setTTFFont(t.font, U.px(step, t.size))
	return measurer
end

function U.textSize(text, kind, step)
	local m = measuring(kind, step)
	m:setText(text)
	return m:getTextSize()
end

-- the height of one line of a kind of text
function U.lineHeight(kind, step)
	return U.textSize('Ag', kind, step).height
end

-- the words of a text in lines no wider than width (OTClient's own wrap lets the last word run past the box); a word
-- wider than the width alone keeps a line of its own
function U.wrap(text, width, kind, step)
	local m = measuring(kind, step)
	local lines, line = {}, ''
	for word in tostring(text or ''):gmatch('%S+') do
		local try = line == '' and word or (line .. ' ' .. word)
		m:setText(try)
		if line ~= '' and m:getTextSize().width > width then
			lines[#lines + 1] = line
			line = word
		else
			line = try
		end
	end
	if line ~= '' then
		lines[#lines + 1] = line
	end
	return lines
end

-- a text cut to one line of a width, with "..." when it did not fit
function U.fitLine(text, width, kind, step)
	local m = measuring(kind, step)
	text = tostring(text or '')
	m:setText(text)
	if m:getTextSize().width <= width then
		return text
	end
	local cut = text
	while #cut > 1 do
		cut = cut:sub(1, -2):gsub('%s+$', '')
		m:setText(cut .. '...')
		if m:getTextSize().width <= width then
			return cut .. '...'
		end
	end
	return '...'
end

-- a pixel-art picture's size for a box: a whole multiple of its own size (sharp), as large as fits
function U.pixelSize(native, box)
	return native * math.max(1, math.floor(box / native))
end

-- the widest of some lines
function U.widest(lines, kind, step)
	local m = measuring(kind, step)
	local most = 0
	for _, line in ipairs(lines) do
		m:setText(line)
		most = math.max(most, m:getTextSize().width)
	end
	return most
end

-- where the painting lies in a w x h window: it covers the window, centred (cut at the sides or the top and bottom);
-- returns x, y, width, height and its scale
function U.artRect(w, h)
	local s = math.max(w / U.ART_W, h / U.ART_H)
	local aw, ah = math.ceil(U.ART_W * s), math.ceil(U.ART_H * s)
	return math.floor((w - aw) / 2), math.floor((h - ah) / 2), aw, ah, s
end

-- the moon in the window: its centre's height and its radius (the launch painting's, or another painting's moon given
-- in its 2560 x 1440 picture)
function U.moon(w, h, moonY, moonR)
	local _, y, _, _, s = U.artRect(w, h)
	return y + (moonY or U.MOON_Y) * s, (moonR or U.MOON_R) * s
end

-- the logo: as wide as this over the 2560 x 1440 paintings (a little wider than their moons), the same on every screen
U.LOGO_W = 830

function U.logoWidth(w, h)
	local _, _, _, _, s = U.artRect(w, h)
	return U.LOGO_W * s
end

-- the logo's pictures (deploy/ltc/make-logo.ps1): one for each of a set of widths, each shown pixel for pixel, as a
-- picture the graphics card shrinks or stretches looks soft (owner 2026-10-04: "should be sharp and crisp")
local logoWidths
local function logoPictures()
	if not logoWidths then
		logoWidths = {}
		for _, name in ipairs(g_resources.listDirectoryFiles('/images/lunaris/wordmark') or {}) do
			local width = tonumber(tostring(name):match('^(%d+)%.png$'))
			if width then
				logoWidths[#logoWidths + 1] = width
			end
		end
		table.sort(logoWidths)
	end
	return logoWidths
end

-- the logo at most `want` pixels wide: the widest of its pictures that fits (the narrowest, shrunk, when none does);
-- returns the size to place it at
function U.logo(widget, want)
	local widths = logoPictures()
	local pick
	for _, width in ipairs(widths) do
		if width <= want then
			pick = width
		end
	end
	local source, width = '/images/lunaris/logo', math.floor(want)
	if pick then
		source, width = '/images/lunaris/wordmark/' .. pick, pick
	elseif widths[1] then
		source = '/images/lunaris/wordmark/' .. widths[1]
	end
	if widget.lunarisLogo ~= source then
		widget.lunarisLogo = source
		widget:setImageSource(source)
	end
	return width, math.floor(width * 150 / 540 + 0.5)
end

-- a widget at a place in the window (the launch screens lay out everything themselves, from the window's size)
function U.place(widget, x, y, width, height)
	widget:setRect({ x = math.floor(x), y = math.floor(y), width = math.max(0, math.floor(width)), height = math.max(0, math.floor(height)) })
end

function U.terminate()
	if measurer and not measurer:isDestroyed() then
		measurer:destroy()
	end
	measurer = nil
end
