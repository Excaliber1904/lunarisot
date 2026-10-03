-- The wheel prototype (test only, never shipped; deploy/WHEEL-RESEARCH.md section 3): answers what the window's design
-- depends on, on PC and on the phone. Opens by itself 8 s after the start, on the login screen.
--   A  rotation: which way setRotation turns and where its pivot is (arrows over unrotated ghosts, odd and even sizes)
--   B  three rings assembled from rotated canonical sectors (each slice: one sprite, rotated and placed around the
--      wheel's centre): seamless rings mean the placement formula and the turning direction are right
--   C  image changes without a repaint: one square only changes its image colour, the other also sets its opacity
--      (a setter that repaints); both log the moment, a screen capture tells when the screen showed it
--   D  touch: a pad logging every press, release (button), move and click; a draggable chip and a drop box
--   E  150 more rotated widgets: the render statistics before and after
-- Everything is logged as "[PROTO] ..." (on the phone: adb logcat).
LunarisWheelProto = {}

local root, logs = nil, {}
local function log(text)
	g_logger.warning('[PROTO] ' .. text) -- (the client's log file leaves out info lines)
end
-- (a mod's files are /<mod>/... on PC; the phone app mounts its mods folder differently: the first path that has them)
local prefix
local function img(name)
	if not prefix then
		for _, p in ipairs({ '/lunaris_wheel_proto/', '/mods/lunaris_wheel_proto/', 'mods/lunaris_wheel_proto/', '/wheel_proto/' }) do
			if g_resources.fileExists(p .. 'white.png') then
				prefix = p
				break
			end
		end
		prefix = prefix or '/lunaris_wheel_proto/'
		g_logger.warning('[PROTO] images from ' .. prefix .. ' (work dir ' .. tostring(g_resources.getWorkDir()) .. ')')
	end
	return prefix .. name
end

local function widget(parent, rect, image, color)
	local w = g_ui.createWidget('UIWidget', parent)
	w:setRect(rect)
	w:setPhantom(true)
	if image then
		w:setImageSource(img(image))
	end
	if color then
		w:setImageColor(color)
	end
	return w
end

local function label(parent, x, y, text)
	local l = g_ui.createWidget('Label', parent)
	l:setRect({ x = x, y = y, width = 300, height = 14 })
	l:setText(text)
	l:setColor('#ffffff')
	l:setPhantom(true)
	return l
end

-- a slice of a ring: the canonical sector rotated to angle a (degrees clockwise from north) about the wheel centre
local ROT_SIGN = 1
local function sector(parent, name, cx, cy, a, color, sign)
	local g = ProtoGeometry[name]
	local rad = math.rad(a)
	local x = cx + g.d * math.sin(rad) - g.w / 2
	local y = cy - g.d * math.cos(rad) - g.h / 2
	local w = widget(parent, { x = math.floor(x + 0.5), y = math.floor(y + 0.5), width = g.w, height = g.h }, name, color)
	w:setRotation((sign or ROT_SIGN) * a)
	return w
end

local function buildRotation(ox, oy)
	label(root, ox, oy - 18, 'A: arrows rotated by 0, 30, 90, -30 (101 px) and 30, 90 (100 px)')
	local cases = { { 101, 0 }, { 101, 30 }, { 101, 90 }, { 101, -30 }, { 100, 30 }, { 100, 90 } }
	for i, c in ipairs(cases) do
		local x = ox + ((i - 1) % 4) * 125
		local y = oy + math.floor((i - 1) / 4) * 125
		local ghost = widget(root, { x = x, y = y, width = c[1], height = c[1] }, 'arrow_' .. c[1])
		ghost:setOpacity(0.35)
		local w = widget(root, { x = x, y = y, width = c[1], height = c[1] }, 'arrow_' .. c[1])
		w:setRotation(c[2])
		label(root, x, y + c[1] + 2, string.format('%d px, %d', c[1], c[2]))
	end
end

local function buildRings(cx, cy)
	label(root, cx - 180, cy - 200, 'B: rings from rotated sectors (r2 +, r4 -, r0 +)')
	-- ring 2: 12 slices at 15 + 30k, turned by +a; ring 4: 4 slices at 45 + 90k turned by -a (the other way, to see
	-- which one fits); ring 0: 4 slices turned by +a
	for k = 0, 11 do
		sector(root, 'sec_r2', cx, cy, 15 + 30 * k, k % 2 == 0 and '#7fe07f' or '#4fb04f', 1)
	end
	for k = 0, 3 do
		sector(root, 'sec_r4', cx, cy, 45 + 90 * k, k % 2 == 0 and '#e07f7f' or '#b04f4f', -1)
	end
	for k = 0, 3 do
		sector(root, 'sec_r0', cx, cy, 45 + 90 * k, k % 2 == 0 and '#7f9fe0' or '#4f6fb0', 1)
	end
	-- the centre
	widget(root, { x = cx - 2, y = cy - 2, width = 5, height = 5 }, 'arrow_101', '#ffff00')
end

local squares = {}
local function buildSquares(ox, oy)
	label(root, ox, oy - 18, 'C: image colour only (left), colour + opacity (right)')
	squares.plain = widget(root, { x = ox, y = oy, width = 60, height = 60 }, 'white', '#ff0000')
	squares.repaint = widget(root, { x = ox + 80, y = oy, width = 60, height = 60 }, 'white', '#ff0000')
	local n = 0
	local function toggle()
		n = n + 1
		local color = n % 2 == 1 and '#00ff00' or '#ff0000'
		squares.plain:setImageColor(color)
		log(string.format('C plain %s at %d', color, g_clock.realMillis()))
		scheduleEvent(function()
			squares.repaint:setImageColor(color)
			squares.repaint:setOpacity(1)
			log(string.format('C repaint %s at %d', color, g_clock.realMillis()))
		end, 700)
		if n < 12 then
			scheduleEvent(toggle, 1500)
		end
	end
	scheduleEvent(toggle, 4000)
end

local function buildTouch(ox, oy)
	label(root, ox, oy - 18, 'D: touch pad (presses, releases, moves, clicks); drag the chip into the box')
	local pad = g_ui.createWidget('UIWidget', root)
	pad:setRect({ x = ox, y = oy, width = 320, height = 150 })
	pad:setBackgroundColor('#20305080')
	pad:setBorderWidth(1)
	pad:setBorderColor('#8090c0')
	local moves, downAt = 0, 0
	pad.onMousePress = function(self, pos, button)
		downAt = g_clock.millis()
		moves = 0
		log(string.format('D press button %d at %d,%d', button, pos.x, pos.y))
		return true
	end
	pad.onMouseRelease = function(self, pos, button)
		log(string.format('D release button %d at %d,%d after %d ms, %d moves', button, pos.x, pos.y, g_clock.millis() - downAt, moves))
		return true
	end
	pad.onMouseMove = function(self, pos, moved)
		moves = moves + 1
		return false
	end
	pad.onClick = function(self)
		log('D click')
	end
	pad.onDoubleClick = function(self)
		log('D double click')
	end
	local chip = g_ui.createWidget('UIWidget', root)
	chip:setRect({ x = ox + 340, y = oy, width = 48, height = 48 })
	chip:setBackgroundColor('#d9b45a')
	chip:setDraggable(true)
	chip.onDragEnter = function(self, pos)
		log(string.format('D drag start at %d,%d', pos.x, pos.y))
		return true
	end
	chip.onDragLeave = function(self, droppedWidget, pos)
		log(string.format('D drag end at %d,%d on %s', pos.x, pos.y, droppedWidget and droppedWidget:getId() or 'nothing'))
		return true
	end
	local box = g_ui.createWidget('UIWidget', root)
	box:setId('protoDropBox')
	box:setRect({ x = ox + 340, y = oy + 70, width = 120, height = 80 })
	box:setBackgroundColor('#30406080')
	box:setBorderWidth(1)
	box:setBorderColor('#d9b45a')
	box.onDrop = function(self, widget, pos)
		log(string.format('D dropped %s at %d,%d', widget and tostring(widget:getId()) or '?', pos.x, pos.y))
		return true
	end
end

local function stats(tag)
	local fps = g_app.getGraphicsFps and g_app.getGraphicsFps() or g_app.getFps()
	log(string.format('E %s: graphics fps %s; render: %s', tag, tostring(fps), (g_stats.get(2, 4, true) or ''):gsub('\n', ' | ')))
end

local function buildStress(cx, cy)
	g_stats.resume()
	scheduleEvent(function() stats('before (about 40 widgets)') end, 3000)
	scheduleEvent(function()
		for i = 1, 150 do
			sector(root, 'sec_r2', cx, cy, (i * 7.3) % 360, '#ffffff', 1):setOpacity(0.06)
		end
		log('E 150 widgets added')
	end, 6000)
	scheduleEvent(function() stats('after (about 190 widgets)') end, 10000)
	scheduleEvent(function() stats('after, again') end, 14000)
end

function LunarisWheelProto.open()
	if root then
		return
	end
	local sw = rootWidget:getWidth()
	root = g_ui.createWidget('UIWidget', rootWidget)
	root:setId('lunarisWheelProto')
	root:setRect({ x = 10, y = 40, width = math.min(1000, sw - 20), height = 620 })
	root:setBackgroundColor('#0d122ae0')
	root:setBorderWidth(1)
	root:setBorderColor('#d9b45a')
	log(string.format('open: root %dx%d, display density %s', rootWidget:getWidth(), rootWidget:getHeight(), tostring(g_window.getDisplayDensity and g_window.getDisplayDensity())))
	buildRotation(30, 40)
	buildRings(780, 300)
	buildSquares(30, 330)
	buildTouch(30, 450)
	buildStress(780, 300)
end

function LunarisWheelProto.init()
	scheduleEvent(LunarisWheelProto.open, 8000)
end

function LunarisWheelProto.terminate()
	if root then
		root:destroy()
		root = nil
	end
end
