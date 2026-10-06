-- LunarisOT C2 map chat (test only, never shipped with the client): the Hall of Phases tour. Run by
-- deploy/maps/hall-of-phases/tour/run-tour.ps1 together with the server test deploy/tests/al0_tour.lua, which moves
-- the character from view to view. This module logs in like a player (credentials from a temporary creds.txt next to
-- it), enters the world, hides names and bars, and takes a screenshot 1.6 s after every move of the character
-- (tour_<n>.png in the client's write dir). When the server turns the character north, the map's ambient light goes
-- to full for that view (the map check in full light); facing south, the client's own setting stays.
-- Writes "[TOUR]" lines to the client log, with the map panel's place in the window for cropping.
-- Staged pictures (C3, deploy/tests/al_staged.lua, creds.txt line 4 "staged"): the creatures' health bars stay on and the
-- game's own light; the names are off (the party's test names never show: this OTClient has no Lua call to rename a
-- creature); a burst for a GIF when the camera faces east (see burst below).
LunarisTour = {}

local cfg, gameStarted, shots, pending = {}, false, 0, nil
local ambient = nil

local function log(text)
	g_logger.warning('[TOUR] ' .. text)
end

local function mapPanel()
	return modules.game_interface and modules.game_interface.getMapPanel and modules.game_interface.getMapPanel()
end

-- the camera facing east (staged pictures): frames every 150 ms for about 4.5 s, for a GIF
local function burst(player, panel)
	local pos = player:getPosition()
	local r = panel and panel:getRect()
	local id = shots + 1
	shots = id
	local frame = 0
	local function one()
		frame = frame + 1
		local file = string.format('burst_%03d_%02d.png', id, frame)
		pcall(g_app.doScreenshot, file)
		log(string.format('BURST %d %d %s at %d,%d,%d map %s', id, frame, file, pos.x, pos.y, pos.z,
			r and string.format('%d,%d,%d,%d', r.x, r.y, r.width, r.height) or '?'))
		if frame < 30 then
			scheduleEvent(one, 150)
		end
	end
	scheduleEvent(one, 200)
end

local function shoot()
	pending = nil
	local player = g_game.getLocalPlayer()
	if not player then
		return
	end
	local panel = mapPanel()
	if cfg.staged and player:getDirection() == East then
		return burst(player, panel)
	end
	-- the server turns the (invisible) character north for a full-light view, south otherwise (OTClient has no
	-- Lua access to a creature's light); staged pictures keep the game's own light
	local full = not cfg.staged and player:getDirection() == North
	local light = { intensity = full and 'full' or 'own' }
	if panel then
		if ambient == nil then
			local ok, value = pcall(function()
				return panel:getMinimumAmbientLight()
			end)
			ambient = ok and value or 0
		end
		pcall(function()
			panel:setMinimumAmbientLight(full and 1 or ambient)
		end)
	end
	-- (one frame for the light change, then the picture)
	scheduleEvent(function()
		shots = shots + 1
		local pos = player:getPosition()
		local file = string.format('tour_%03d.png', shots)
		pcall(g_app.doScreenshot, file)
		local r = panel and panel:getRect()
		log(string.format('SHOT %d %s at %d,%d,%d light %s map %s', shots, file, pos.x, pos.y, pos.z, tostring(light and light.intensity),
			r and string.format('%d,%d,%d,%d', r.x, r.y, r.width, r.height) or '?'))
	end, 250)
end

local function onPositionChange(creature, newPos, oldPos)
	if not gameStarted or not creature:isLocalPlayer() then
		return
	end
	if pending then
		removeEvent(pending)
	end
	pending = scheduleEvent(shoot, 1600)
end

-- the client's question after a close that was not normal ("Send a Report?") would sit over every picture: answered
-- "Don't Send" (its escape)
local function dismissReportQuestion()
	for _, child in ipairs(rootWidget:getChildren()) do
		-- (a message box's title is its child 'title', UIMessageBox.display)
		local ok, text = pcall(function()
			return child.title and child.title:getText() or child:getText()
		end)
		if ok and type(text) == 'string' and text:find('Send a Report', 1, true) then
			-- (displayGeneralBox connects its escape callback: a signal, called with signalcall)
			if child.onEscape and signalcall then
				pcall(signalcall, child.onEscape, child)
			elseif child.onEscape then
				pcall(child.onEscape, child)
			end
			if not child:isDestroyed() then
				child:destroy()
			end
			log('answered the report question: Don\'t Send')
		end
	end
end

local function onGameEnd()
	-- the server logs the character out at the end of the tour: the client closes normally
	if gameStarted then
		log('logged out; closing')
		scheduleEvent(function()
			g_app.exit()
		end, 1000)
	end
end

local function onGameStart()
	if gameStarted then
		return
	end
	gameStarted = true
	log('entered the world')
	dismissReportQuestion()
	scheduleEvent(function()
		dismissReportQuestion()
		-- the health and mana circle around the character (a Lunaris Client option) stays out of the pictures
		pcall(function()
			local hud = g_modules.getModule('game_healthcircle')
			if hud and hud:isLoaded() then
				hud:unload()
			end
		end)
		local panel = mapPanel()
		if panel then
			-- (staged pictures keep the health bars; the names are off, so the party's test names never show)
			for _, call in ipairs(cfg.staged and { 'setDrawNames', 'setDrawManaBar', 'setDrawPlayerBars' } or { 'setDrawNames', 'setDrawHealthBars', 'setDrawManaBar', 'setDrawPlayerBars' }) do
				pcall(function()
					panel[call](panel, false)
				end)
			end
			-- no square under the mouse marked
			pcall(function()
				panel:setCrosshairTexture('')
			end)
			pcall(function()
				panel:setDrawHighlightTarget(false)
			end)
			-- sharp pixels when the map is scaled (OTClient's "no antialiasing")
			pcall(function()
				panel:setAntiAliasingMode(0)
			end)
			local r = panel:getRect()
			log(string.format('map panel %d,%d,%d,%d; write dir %s', r.x, r.y, r.width, r.height, g_resources.getWriteDir()))
		end
	end, 1000)
end

local function pickCharacter(tries)
	local screen = _G.LunarisScreen
	if screen and screen.showing and screen.showing('chars') then
		if not screen.choose(cfg.character) then
			log('FAIL character list: ' .. cfg.character .. ' not in it')
			return
		end
		scheduleEvent(function()
			screen.find('chars', 'enterButton').onClick()
		end, 2000)
		return
	end
	local list = rootWidget:recursiveGetChildById('characters')
	if list and list:getChildCount() > 0 and list:isVisible() then
		for _, child in ipairs(list:getChildren()) do
			if child.characterName == cfg.character then
				list:focusChild(child)
				scheduleEvent(function()
					_G.CharacterList.doLogin()
				end, 2000)
				return
			end
		end
		log('FAIL character list: ' .. cfg.character .. ' not in it')
		return
	end
	if tries > 60 then
		log('FAIL character list: never shown')
		return
	end
	scheduleEvent(function()
		pickCharacter(tries + 1)
	end, 500)
end

function LunarisTour.init()
	local text = g_resources.fileExists('/lunaris_tour/creds.txt') and g_resources.readFileContents('/lunaris_tour/creds.txt')
	if not text then
		return -- not a tour run
	end
	local lines = {}
	for line in text:gmatch('[^\r\n]+') do
		lines[#lines + 1] = line
	end
	cfg = { email = lines[1], password = lines[2], character = lines[3], staged = lines[4] == 'staged' }
	connect(g_game, { onGameStart = onGameStart, onGameEnd = onGameEnd })
	connect(LocalPlayer, { onPositionChange = onPositionChange })
	log('start; write dir ' .. g_resources.getWriteDir())
	scheduleEvent(function()
		local function atLogin(tries)
			if _G.LunarisScreen and not _G.LunarisScreen.showing('login') and tries < 60 then
				scheduleEvent(function()
					atLogin(tries + 1)
				end, 500)
				return
			end
			local screen = _G.LunarisScreen
			dismissReportQuestion()
			if screen and screen.showing and screen.showing('login') then
				screen.find('login', 'emailField'):setText(cfg.email)
				screen.find('login', 'passwordField'):setText(cfg.password)
				log('pressing Sign In')
				screen.find('login', 'loginButton').onClick()
			else
				rootWidget:recursiveGetChildById('accountNameTextEdit'):setText(cfg.email)
				rootWidget:recursiveGetChildById('accountPasswordTextEdit'):setText(cfg.password)
				log('calling EnterGame.doLogin')
				_G.EnterGame.doLogin()
			end
			pickCharacter(0)
		end
		scheduleEvent(function()
			atLogin(0)
		end, 6000)
	end, 3000)
end
