-- The deep check, phase "minimap" (client chat 2, 2026-10-07; deploy/CLIENT-MINIMAP-CHAT-PROMPT.md part A): the minimap
-- on server 1 as a player uses it, every input real. deep_login.lua signed in; the character enters at the Thais temple
-- and the minimap must show the real map: its picture is sampled (the runner's "pixels") and its colours compared with
-- what our map gives those squares (the runner's "expect": deploy\ltc\minimap\make-minimap.ps1 -At, tools\minimapgen).
-- A GOD scene (deploy/tests/ltc_minimap_moves.lua) moves the character at each turn it makes (Ctrl and an arrow key): the
-- Thais depot, the cellar below the temple (floor 8), the gate hall of the Hall of Phases (our own map, floor 12; the
-- rooms behind its gate are left off the minimap during the beta), back to the temple. Then walking, a railing put down
-- and taken away, the static map moving with the seen squares at 2 squares a pixel, the Cyclopedia's map tab, zoom by
-- the buttons and the mouse wheel, the full map, a mark; the client is closed with its window's close
-- button and started again, and deep_restart.lua finds the mark again. The client's memory is noted along the way.
local T = DeepTest
if not T or not T.active or T.PHASE ~= 'minimap' then
	return
end
local FIRST = T.NAMES[1]
local TEMPLE = { x = 32369, y = 32241, z = 7 }
-- squares whose colour is checked near each place (at least 10 squares from the character: its cross lies over the
-- middle of the minimap); their colours come from our map ("expect")
local AROUND_TEMPLE = {
	{ x = 32369, y = 32255, z = 7, what = 'a street' },
	{ x = 32345, y = 32253, z = 7, what = 'a wall' },
	{ x = 32382, y = 32241, z = 7, what = 'grass' },
	{ x = 32350, y = 32240, z = 7, what = 'a wooden floor' },
	{ x = 32360, y = 32273, z = 7, what = 'water' },
}
-- after the walk the character stands at 32370,32241; at zoom 2 (4 pixels a square) the minimap shows 28 x 27 squares:
-- these lie away from the cross and outside what the character sees, so they come from the static map: they check that
-- it lines up with the seen squares at 4 pixels a square (cxx c11; OTClient placed it up to a square right and down). The
-- fence-like square (a red item lying on the street) shows red as on CipSoft's own map
local ZOOMED = {
	{ x = 32382, y = 32241, z = 7, what = 'grass' },
	{ x = 32360, y = 32253, z = 7, what = 'an item lying on the street, red as on CipSoft\'s map' },
	{ x = 32364, y = 32232, z = 7, what = 'a square of the temple' },
}
-- the grass square the scene puts a wooden railing on and takes it from again (deploy/tests/ltc_minimap_moves.lua): a
-- plain item with an automap colour (red), which OTClient 4.1's colour rule left out
local RAILING_AT, RAILING = { x = 32375, y = 32245, z = 7 }, 2154
local STOPS = {
	{ key = 'ctrl+up', pos = { x = 32352, y = 32226, z = 7 }, name = 'the Thais depot', shot = 'm2-depot',
		around = { { x = 32369, y = 32241, z = 7, what = 'the temple' }, { x = 32365, y = 32241, z = 7, what = 'a wall' } } },
	-- (underground our map draws 45% of the squares around it: tools/minimapgen ASCII, 2026-10-07)
	{ key = 'ctrl+right', pos = { x = 32369, y = 32241, z = 8 }, name = 'the cellar below the temple', shot = 'm3-floor8', share = 0.3,
		around = { { x = 32355, y = 32220, z = 8, what = 'a square of floor 8' }, { x = 32390, y = 32260, z = 8, what = 'a square of floor 8' } } },
	-- (an island of our own map in nothing, so most of the minimap stays black there: share is the least part of it that
	-- is not black, about 10% from the map; the rooms behind the gate, door and lever are left off during the beta)
	{ key = 'ctrl+down', pos = { x = 33093, y = 33109, z = 12 }, name = 'the gate hall of the Hall of Phases', shot = 'm4-hall-of-phases', share = 0.05,
		around = {
			{ x = 33105, y = 33102, z = 12, what = 'the gate hall\'s floor (open to everyone)' },
			{ x = 33054, y = 33106, z = 12, what = 'the binding circle (behind the lever: left off during the beta)' },
			{ x = 33081, y = 33100, z = 12, what = 'the inner hall (behind the Door of Phases: left off during the beta)' },
			{ x = 33080, y = 33155, z = 12, what = 'a wing (behind the Gate of Phases: left off during the beta)' },
		} },
	{ key = 'ctrl+left', pos = TEMPLE, name = 'the Thais temple', shot = 'm5-temple-again', around = AROUND_TEMPLE },
}

-- the cause, seen from outside: when does the minimap module empty the minimap (g_minimap.clean), and was the map the
-- client had just been sent already there? (OTClient 4.1's game_minimap empties it in its onGameStart, which the module
-- controller runs one event later, after the first map description)
local cleans = {}
local realClean = g_minimap.clean
g_minimap.clean = function(...)
	local player = g_game.getLocalPlayer()
	local p = g_game.isOnline() and player and player:getPosition() or nil
	cleans[#cleans + 1] = { online = g_game.isOnline(), mapThere = p ~= nil and p.x ~= 65535 and g_map.getTile(p) ~= nil }
	return realClean(...)
end
-- (put back on every way out: the last step below, or T.finish when the run stops early)
T.onFinish(function()
	g_minimap.clean = realClean
end)

local function minimap()
	return modules.game_minimap and modules.game_minimap.getMiniMapUi and modules.game_minimap.getMiniMapUi() or nil
end
local function panel()
	local c = modules.game_minimap and modules.game_minimap.mapController
	return c and c.ui
end
local function samePos(a, b)
	return a and b and a.x == b.x and a.y == b.y and a.z == b.z
end
local function posText(p)
	return p and string.format('%d,%d,%d', p.x, p.y, p.z) or 'nil'
end
-- the first shown widget below root that passes test(widget)
local function findIn(root, test)
	local found
	local function walk(w)
		if found or not w:isVisible() then
			return
		end
		if test(w) then
			found = w
			return
		end
		for _, c in ipairs(w:getChildren()) do
			walk(c)
		end
	end
	if root then
		walk(root)
	end
	return found
end
local function memoryNote(label)
	T.add(function()
		T.request('memory', '', function(ok, result)
			T.log('NOTE the client\'s memory ' .. label .. ': ' .. tostring(result))
			T.nextStep()
		end)
	end)
end

-- the minimap's picture: most of it the map (not black), and each square's colour the one our map gives it
local function pictureStep(where, squares, widgetFn, minShare)
	minShare = minShare or 0.6
	T.add(function()
		local mm = (widgetFn or minimap)()
		if not T.check(mm ~= nil and mm:isVisible(), 'the minimap is shown (' .. where .. ')') then
			T.nextStep()
			return
		end
		local wanted, points, used = {}, {}, {}
		local r = mm:getRect()
		for _, s in ipairs(squares or {}) do
			-- (only squares the minimap shows: in its frame, on its floor)
			local p = mm:getTilePoint(s)
			if p and p.x >= r.x + 2 and p.y >= r.y + 2 and p.x < r.x + r.width - 2 and p.y < r.y + r.height - 2 then
				wanted[#wanted + 1] = posText(s)
				points[#points + 1] = T.point(p.x, p.y)
				used[#used + 1] = s
			end
		end
		local function expect(done)
			if #wanted == 0 then
				done(true, '')
				return
			end
			T.request('expect', table.concat(wanted, ';'), done, 60)
		end
		expect(function(ok1, expected)
			local want = {}
			for c in tostring(expected or ''):gmatch('[^;]+') do
				want[#want + 1] = c
			end
			T.request('pixels', T.rectArgs(mm) .. (#points > 0 and (' ' .. table.concat(points, ' ')) or ''), function(ok2, answer)
				local share = tonumber(tostring(answer):match('nonblack=([%d%.]+)')) or 0
				T.check(share >= minShare, string.format('the minimap shows the map at %s: %d%% of it is not black (at least %d%%; %s)', where, math.floor(share * 100),
					math.floor(minShare * 100), tostring(answer):match('^%S+ %S+') or tostring(answer)))
				local got = {}
				for c in (tostring(answer):match('at=(%S+)') or ''):gmatch('[^;]+') do
					got[#got + 1] = c
				end
				for i, s in ipairs(used) do
					local g, w = got[i] or '-', want[i] or '?'
					local same = false
					local gr, gg, gb = g:match('^(%d+),(%d+),(%d+)$')
					local wr, wg, wb = w:match('^(%d+),(%d+),(%d+)$')
					if gr and wr then
						same = math.abs(gr - wr) <= 6 and math.abs(gg - wg) <= 6 and math.abs(gb - wb) <= 6
					end
					T.check(same, string.format('at %s, %s (%s) has the colour our map gives it (%s; expected %s)', where, s.what, posText(s), g, w))
				end
				T.nextStep()
			end)
		end)
	end)
end

-- 1. the character list's memory, the scene, then into the game at the temple
memoryNote('on the character list')
T.add(function()
	T.request('scene', 'ltc_minimap_moves 460', function(ok)
		T.check(ok, 'the runner started the server scene (GOD runs ltc_minimap_moves)')
		T.nextStep()
	end)
end)
T.add(function()
	local row = T.rowOf(FIRST)
	if not T.check(row ~= nil, 'the first character has its row') then
		T.finish()
		return
	end
	T.act('click', T.middle(row), function() return T.chosenName() == FIRST end, 3, 'a click chooses ' .. FIRST)
end)
T.add(function()
	T.act('key', 'enter', function()
		return g_game.isOnline() and g_game.getLocalPlayer() ~= nil and modules.game_interface.getMapPanel():isVisible()
	end, 30, 'Enter: in the game with ' .. FIRST)
end)
-- (a first login: the welcome is closed with Enter and Customise Character with its Cancel, as a player does; the
-- order of the two is deep_game.lua's check)
T.addFirstLoginSteps(false)
T.add(function()
	local p = g_game.getLocalPlayer():getPosition()
	T.check(samePos(p, TEMPLE), 'in the game at the Thais temple (' .. posText(p) .. ')')
	-- the cause: the minimap must keep what the client was sent at the login
	local wiped = false
	for _, c in ipairs(cleans) do
		if c.online and c.mapThere then
			wiped = true
		end
	end
	T.log(string.format('NOTE g_minimap.clean ran %d time(s) since the client started; with the map already there: %s', #cleans, tostring(wiped)))
	T.check(not wiped, 'the minimap keeps the squares the client was sent at the login (nothing empties it once the map is there)')
	local mm = minimap()
	T.check(mm ~= nil and mm.isUseStaticMinimap ~= nil and mm:isUseStaticMinimap(), 'the minimap draws the whole map (our static map files) under what the character sees')
	T.check(g_satelliteMap.hasMinimapChunksForFloor(7) and g_satelliteMap.hasMinimapChunksForFloor(12), 'the client has static minimap files for floor 7 and floor 12')
	local c = mm and mm:getCameraPosition()
	T.check(samePos(c, p), 'the minimap is centred on the character (' .. posText(c) .. ')')
	T.nextStep()
end)
T.addShot('m1-temple')
pictureStep('the Thais temple', AROUND_TEMPLE)
memoryNote('in the game at the temple')

-- 2. each turn takes the character to the next place; the minimap follows (its centre, its floor, its picture)
for i, stop in ipairs(STOPS) do
	if i == 1 then
		-- (the scene waits for a turn: face another way first)
		T.add(function()
			T.request('key', 'ctrl+down', function() scheduleEvent(T.nextStep, 600) end)
		end)
	end
	T.add(function()
		T.act('key', stop.key, function() return samePos(g_game.getLocalPlayer():getPosition(), stop.pos) end, 10,
			'a turn (' .. stop.key .. '): the scene takes the character to ' .. stop.name)
	end)
	T.add(function()
		scheduleEvent(function()
			local mm, p = minimap(), g_game.getLocalPlayer():getPosition()
			local c = mm and mm:getCameraPosition()
			T.check(samePos(c, p), string.format('the minimap follows to %s (its centre %s, the character %s)', stop.name, posText(c), posText(p)))
			local cross = mm and mm.cross
			T.check(cross ~= nil and samePos(cross.pos, p), 'its cross is on the character (' .. posText(cross and cross.pos) .. ')')
			T.nextStep()
		end, 1500)
	end)
	T.addShot(stop.shot)
	pictureStep(stop.name, stop.around, nil, stop.share)
end
memoryNote('after the four places')

-- 3. walking: three steps east and two back (Quentin wanders next to the temple's middle: the last square west may be
-- his); the minimap's centre and its cross go along. (A square a creature stands on can't be walked into: a step waits
-- until its square is free, and when the character did not move at all, Quentin stepped in at the last moment, the key
-- is pressed once more; 2026-10-07, a run at 1020 x 644 found him there. The check is the minimap, not Quentin)
for _, walk in ipairs({ { key = 'right', dx = 1, steps = 3 }, { key = 'left', dx = -1, steps = 2 } }) do
	for n = 1, walk.steps do
		T.add(function()
			local from = g_game.getLocalPlayer():getPosition()
			local to = { x = from.x + walk.dx, y = from.y, z = from.z }
			local label = string.format('a step %s (%d): the character, the minimap\'s centre and its cross at %s', walk.key, n, posText(to))
			local function arrived()
				local mm, p = minimap(), g_game.getLocalPlayer():getPosition()
				return samePos(p, to) and samePos(mm:getCameraPosition(), p) and mm.cross ~= nil and samePos(mm.cross.pos, p)
			end
			local function free()
				local tile = g_map.getTile(to)
				return tile ~= nil and #tile:getCreatures() == 0
			end
			local function press(try)
				if not free() then
					T.log('NOTE ' .. posText(to) .. ' holds a creature: the step waits until it is free (up to 15 s)')
				end
				T.waitFor(free, 15, function()
					T.request('key', walk.key, function(ok)
						if not ok then
							T.check(false, label .. ' (the runner never did "key")')
							T.finish()
							return
						end
						T.waitFor(arrived, 5, function(result)
							if not result and try == 1 and samePos(g_game.getLocalPlayer():getPosition(), from) then
								T.log('NOTE the character did not move at the first press: the key once more')
								press(2)
								return
							end
							T.check(result, label)
							T.nextStep()
						end)
					end)
				end)
			end
			press(1)
		end)
	end
end
pictureStep('the temple after walking', AROUND_TEMPLE)

-- 3b. (at 1 pixel a square: each pixel is exactly one square, whatever the drawing's rounding at other zooms)
-- a change the minimap files can't have: the scene puts a wooden railing on a temple square in sight (a turn north) and
-- takes it away (a turn east); the minimap draws what the character sees over the files, a railing in its own red as on
-- CipSoft's map (cxx c11: without it the files alone were drawn, and OTClient's rule left a lying item out)
local function railingThere()
	local tile = g_map.getTile(RAILING_AT)
	for _, thing in ipairs(tile and tile:getThings() or {}) do
		if thing:getId() == RAILING then
			return true
		end
	end
	return false
end
local function colourRgb(c)
	return string.format('%d,%d,%d', math.floor(c / 36) % 6 * 51, math.floor(c / 6) % 6 * 51, c % 6 * 51)
end
local function squareColourStep(text, want)
	T.add(function()
		local mm = minimap()
		local p = mm:getTilePoint(RAILING_AT)
		T.request('pixels', T.rectArgs(mm) .. ' ' .. T.point(p.x, p.y), function(ok, answer)
			local got = tostring(answer):match('at=(%S+)') or '-'
			local w = want()
			local gr, gg, gb = got:match('^(%d+),(%d+),(%d+)$')
			local wr, wg, wb = w:match('^(%d+),(%d+),(%d+)$')
			T.check(gr ~= nil and wr ~= nil and math.abs(gr - wr) <= 6 and math.abs(gg - wg) <= 6 and math.abs(gb - wb) <= 6,
				string.format('%s: the square %s shows %s (expected %s)', text, posText(RAILING_AT), got, w))
			T.nextStep()
		end)
	end)
end
local floorColour
T.add(function()
	T.request('expect', posText(RAILING_AT), function(ok, answer)
		floorColour = tostring(answer):match('^(%d+,%d+,%d+)') or '?'
		T.nextStep()
	end, 60)
end)
T.add(function()
	T.act('key', 'ctrl+up', railingThere, 10, 'a turn north: the scene puts a wooden railing on ' .. posText(RAILING_AT) .. ' (the client sees it)')
end)
T.add(function()
	scheduleEvent(T.nextStep, 800)
end)
T.addShot('m6b-railing')
squareColourStep('a railing put since the minimap files were made shows in its own red', function()
	local thingType = g_things.getThingType(RAILING, ThingCategoryItem)
	return colourRgb(thingType and thingType:getMinimapColor() or 0)
end)
T.add(function()
	T.act('key', 'ctrl+right', function() return not railingThere() end, 10, 'a turn east: the scene takes the railing away')
end)
T.add(function()
	scheduleEvent(T.nextStep, 800)
end)
squareColourStep('taken away again, the square shows its floor', function() return floorColour end)

-- 3c. (the c11 review, 2026-10-07) at 2 squares a pixel too the static map stays under the squares the character has
-- seen: the seen squares alone (the static map off) and the static map alone (the seen squares saved aside, emptied and
-- loaded again after) are pictured with the camera on the character and a square right and down from it. Each layer is
-- compared with itself: when the camera moves, the static map must move by the same pixels as the seen squares (each
-- match exact). OTClient's corner moved the static map at other steps than the seen squares: a pixel off every other
-- step, a seam where seen and unseen squares meet. (The two layers are not compared with each other: zoomed out the
-- files keep one colour for 2 x 2 squares and the seen squares show one of the four, so they differ where squares do,
-- and the best shift between them leans a pixel even on the right code; that comparison is a NOTE. So this check
-- catches a static map that moves at other steps, not one off by the same pixel everywhere: the arithmetic, worked
-- through for every zoom by two reviews, covers that.) The cross and the minimap's own buttons are hidden meanwhile;
-- all of it is put back
local SEEN_FILE = '/lunaris-deep-minimap-seen.otmm'
local aside = { places = {}, hidden = {}, saved = false, back = false }
local function showOverlays()
	for _, w in ipairs(aside.hidden) do
		if not w:isDestroyed() then
			w:setVisible(true)
		end
	end
	aside.hidden = {}
end
local function seenBack()
	if aside.saved and not aside.back then
		aside.back = true
		realClean()
		return g_minimap.loadOtmm(SEEN_FILE)
	end
	return false
end
T.onFinish(function()
	seenBack()
	showOverlays()
	local mm = minimap()
	if mm then
		mm:setUseStaticMinimap(true)
	end
	pcall(g_resources.deleteFile, SEEN_FILE)
end)
T.add(function()
	local before = minimap():getZoom()
	T.act('click', T.middle(panel():getChildById('zoomOut')), function() return minimap():getZoom() == before - 1 end, 3,
		'its zoom-out button zooms out once (' .. before .. ' -> ' .. (before - 1) .. ')')
end)
T.add(function()
	local mm = minimap()
	local p = g_game.getLocalPlayer():getPosition()
	-- (an even and an odd camera x and y)
	aside.places = { { x = p.x, y = p.y, z = p.z }, { x = p.x + 1, y = p.y + 1, z = p.z } }
	for _, c in ipairs(mm:getChildren()) do
		if c:isVisible() then
			c:setVisible(false)
			aside.hidden[#aside.hidden + 1] = c
		end
	end
	T.check(mm:getScale() == 0.5, 'the minimap draws 2 squares a pixel (its scale ' .. tostring(mm:getScale()) .. ')')
	T.nextStep()
end)
local function grabStep(name, place, staticOn)
	T.add(function()
		local mm = minimap()
		mm:setCameraPosition(aside.places[place])
		mm:setUseStaticMinimap(staticOn)
		scheduleEvent(T.nextStep, 400)
	end)
	T.add(function()
		T.request('grab', T.rectArgs(minimap()) .. ' ' .. name, function(ok)
			minimap():setUseStaticMinimap(true)
			T.check(ok, string.format('pictured: %s at %s', name, posText(aside.places[place])))
			T.nextStep()
		end)
	end)
end
grabStep('seen1', 1, false)
grabStep('seen2', 2, false)
T.add(function()
	g_minimap.saveOtmm(SEEN_FILE)
	aside.saved = g_resources.fileExists(SEEN_FILE)
	if T.check(aside.saved, 'the seen squares are saved aside (' .. SEEN_FILE .. ')') then
		realClean()
	end
	T.nextStep()
end)
grabStep('static1', 1, true)
grabStep('static2', 2, true)
T.add(function()
	T.check(seenBack(), 'the seen squares are loaded again')
	T.nextStep()
end)
grabStep('seenback1', 1, false)
local moves = {}
for _, layer in ipairs({ 'seen', 'static' }) do
	T.add(function()
		T.request('align', layer .. '1 ' .. layer .. '2', function(ok, answer)
			moves[layer] = ok and tostring(answer) or 'no answer'
			T.nextStep()
		end)
	end)
end
T.add(function()
	local function shift(answer)
		local dx, dy, share, n = answer:match('best=(%-?%d+),(%-?%d+) share=([%d%.]+) at0=[%d%.]+ n=(%d+)')
		return dx and (dx .. ',' .. dy) or nil, tonumber(share), tonumber(n)
	end
	local seen, seenShare, seenN = shift(moves.seen)
	local static, staticShare, staticN = shift(moves.static)
	-- (exact: a layer against itself; n, the pixels compared: enough of the seen squares to see a move)
	T.check(seen ~= nil and seen == static and seenShare <= 0.01 and staticShare <= 0.01 and seenN >= 40,
		string.format('at 2 squares a pixel, the camera a square right and down: the static map moves by the same pixels as the seen squares (the seen squares %s; the static map %s)',
			moves.seen, moves.static))
	T.nextStep()
end)
T.add(function()
	T.request('align', 'seen1 static1', function(ok, answer)
		T.log('NOTE at 2 squares a pixel the seen squares against the static map (not a check: the two are made smaller differently): ' .. tostring(answer))
		T.nextStep()
	end)
end)
T.add(function()
	T.request('align', 'seen1 seenback1', function(ok, answer)
		local at0 = tonumber(tostring(answer):match('at0=([%d%.]+)'))
		T.check(ok and at0 ~= nil and at0 <= 0.02, 'the seen squares are back as they were (' .. tostring(answer) .. ')')
		T.nextStep()
	end)
end)
T.add(function()
	showOverlays()
	minimap():reset()
	pcall(g_resources.deleteFile, SEEN_FILE)
	local before = minimap():getZoom()
	T.act('click', T.middle(panel():getChildById('zoomIn')), function() return minimap():getZoom() == before + 1 end, 3,
		'its zoom-in button zooms in again (' .. before .. ' -> ' .. (before + 1) .. ')')
end)

-- 4. zoom: the panel's buttons (+ twice, then - twice), then the mouse wheel over the minimap
T.add(function()
	local zoomIn = panel() and panel():getChildById('zoomIn')
	if not T.check(zoomIn ~= nil and zoomIn:isVisible(), 'the minimap panel has its zoom-in button') then
		T.nextStep()
		return
	end
	local before = minimap():getZoom()
	T.act('click', T.middle(zoomIn), function() return minimap():getZoom() == before + 1 end, 3, 'its zoom-in button zooms in (' .. before .. ' -> ' .. (before + 1) .. ')')
end)
T.add(function()
	local before = minimap():getZoom()
	T.act('click', T.middle(panel():getChildById('zoomIn')), function() return minimap():getZoom() == before + 1 end, 3, 'and once more (' .. (before + 1) .. ')')
end)
T.addShot('m6-zoomed-in')
pictureStep('the temple, zoomed in', ZOOMED)
for n = 1, 2 do
	T.add(function()
		local before = minimap():getZoom()
		T.act('click', T.middle(panel():getChildById('zoomOut')), function() return minimap():getZoom() == before - 1 end, 3,
			'its zoom-out button zooms out (' .. before .. ' -> ' .. (before - 1) .. ')')
	end)
end
T.add(function()
	local before = minimap():getZoom()
	T.act('wheel', T.middle(minimap()) .. ' 2', function() return minimap():getZoom() == before + 2 end, 3,
		'the mouse wheel over the minimap zooms in, two notches (' .. before .. ' -> ' .. (before + 2) .. ')')
end)
T.add(function()
	local before = minimap():getZoom()
	T.act('wheel', T.middle(minimap()) .. ' -2', function() return minimap():getZoom() == before - 2 end, 3,
		'and back out, two notches (' .. before .. ' -> ' .. (before - 2) .. ')')
end)
pictureStep('the temple after zooming', AROUND_TEMPLE)

-- 5. the Cyclopedia's map tab, opened and closed: the minimap is still drawn after it (the tab empties and reloads the
-- minimap and shares the static map with it)
local function cycloUi()
	local c = modules.game_cyclopedia and modules.game_cyclopedia.controllerCyclopedia
	return c and c.ui
end
local function cycloMap()
	local base = cycloUi() and cycloUi():recursiveGetChildById('MapBase')
	return base and base:getChildById('minimap')
end
local function mainButton(id)
	local mp = modules.game_mainpanel
	local ui = mp and mp.optionsController and mp.optionsController.ui
	return ui and ui:recursiveGetChildById(id)
end
T.add(function()
	local button = mainButton('CyclopediaButton')
	if not T.check(button ~= nil and button:isVisible(), 'the Cyclopedia\'s button is on the main panel') then
		T.nextStep()
		return
	end
	T.act('click', T.middle(button), function() return cycloUi() ~= nil and cycloUi():isVisible() end, 8, 'a click opens the Cyclopedia')
end)
T.add(function()
	local tab = cycloUi() and cycloUi():recursiveGetChildById('map')
	if not T.check(tab ~= nil and tab:isVisible(), 'the Cyclopedia has its map tab') then
		T.nextStep()
		return
	end
	T.act('click', T.middle(tab), function() return cycloMap() ~= nil and cycloMap():isVisible() end, 8, 'its map tab opens')
end)
T.add(function()
	scheduleEvent(T.nextStep, 1500)
end)
T.addShot('m7-cyclopedia-map')
pictureStep('the Cyclopedia\'s map tab', {}, cycloMap)
T.add(function()
	local close = cycloUi() and cycloUi():recursiveGetChildById('CloseButton')
	T.act('click', T.middle(close), function() return not (cycloUi() and cycloUi():isVisible()) end, 5, 'the Cyclopedia closes with its close button')
end)
T.add(function()
	scheduleEvent(T.nextStep, 800)
end)
pictureStep('the temple after the Cyclopedia\'s map', AROUND_TEMPLE)

-- 6. the full map: the panel's map button opens the big map (the Cyclopedia's map tab), and it closes again
T.add(function()
	local full = panel() and panel():getChildById('fullMap')
	if not T.check(full ~= nil and full:isVisible(), 'the minimap panel has its full-map button') then
		T.nextStep()
		return
	end
	T.act('click', T.middle(full), function() return cycloMap() ~= nil and cycloMap():isVisible() end, 8, 'its full-map button opens the big map')
end)
T.add(function()
	scheduleEvent(T.nextStep, 1500)
end)
T.addShot('m8-full-map')
pictureStep('the big map', {}, cycloMap)
T.add(function()
	local close = cycloUi() and cycloUi():recursiveGetChildById('CloseButton')
	T.act('click', T.middle(close), function() return not (cycloUi() and cycloUi():isVisible()) end, 5, 'the big map closes with its close button')
end)

-- 7. a mark: a right-click on the minimap 15 squares east of the character, "Create mark", an icon, a description, Enter
local markPos
-- (the window OTClient makes for it: a MinimapFlagWindow on the root, its icons flag0-flag19 and its description field)
local function flagWindow()
	return findIn(rootWidget, function(w) return w:getChildById('flag3') ~= nil and w:getChildById('description') ~= nil end)
end
T.add(function()
	local mm, p = minimap(), g_game.getLocalPlayer():getPosition()
	markPos = { x = p.x + 15, y = p.y, z = p.z }
	local point = mm:getTilePoint(markPos)
	T.act('rclick', T.point(point.x, point.y), function() return T.menuItem('Create mark') ~= nil end, 3, 'a right-click on the minimap shows "Create mark"')
end)
T.add(function()
	local item = T.menuItem('Create mark')
	if not item then
		T.request('key', 'escape', function() T.nextStep() end)
		return
	end
	T.act('click', T.middle(item), function() return flagWindow() ~= nil end, 3, '"Create mark" opens its window')
end)
T.add(function()
	local window = flagWindow()
	local icon = window and window:getChildById('flag3')
	if not T.check(icon ~= nil, 'the window offers the marks\' icons') then
		T.nextStep()
		return
	end
	T.act('click', T.middle(icon), function() return icon:isChecked() end, 3, 'a click chooses the fourth icon')
end)
local markText = 'deep mark ' .. T.RUNWORD
T.add(function()
	local field = flagWindow() and flagWindow():getChildById('description')
	T.act('click', T.middle(field), function() return T.keysReach(field) end, 3, 'a click into the description: the keys go there')
end)
T.add(function()
	local field = flagWindow():getChildById('description')
	T.act('type', T.hex(markText), function() return field:getText() == markText end, 5, 'the description typed')
end)
T.add(function()
	T.act('key', 'enter', function()
		local flag = minimap():getFlag(markPos)
		return flagWindow() == nil and flag ~= nil and flag.description == markText and tonumber(flag.icon) == 3
	end, 3, 'Enter makes the mark at ' .. posText(markPos))
end)
T.addShot('m9-mark')
memoryNote('at the end')

-- 8. out (Ctrl+L), what must be kept written down, and the client closed with its window's close button
T.add(function()
	T.act('key', 'ctrl+l', function() return not g_game.isOnline() and LunarisScreen.showing('chars') end, 15, 'Ctrl+L logs out')
end)
T.add(function()
	g_minimap.clean = realClean
	T.keep['minimapmark'] = string.format('%s|3|%s', posText(markPos), markText)
	T.saveState()
	T.log(string.format('DONE %d passed, %d failed (phase minimap)', T.passed, T.failed))
	T.request('restart', 'restart', function() end, 120)
end)
