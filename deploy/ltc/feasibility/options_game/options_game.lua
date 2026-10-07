-- The options that need a character in the game (test only: never shipped; client launch chat, 2026-10-04; owner D70;
-- deploy/ltc/fixes/options-lunaris.diff). deploy/ltc/feasibility/options-game-run.ps1 puts this mod in mods\ with
-- creds.txt (e-mail, password, character) for the run only. Played through LunarisOT's Sign In card and character list.
--   A. Always Turn When Walking Into a Wall: a step into a wall turns the character (on), and does not (off);
--   B. Stay Logged In for Session off: a logout the player asks for ends the session: the Sign In card, no session key;
--   C. on: the logout comes back to the character list;
--   D. the Helper's Reconnect on: a logout the player asks for is never undone (OTClient 4.1 never sent the onLogout the
--      reconnect waited for, so it logged the character in again 2.5 s later);
--   E. Auto Loot (Gameplay): the server's !autoloot setting, changed from the page and confirmed by the server.
-- Results are "[OPTGAME] ..." lines in the log; the character's own settings are put back.
OptionsGame = {}

local passed, failed = 0, 0
local function log(text)
	g_logger.warning('[OPTGAME] ' .. text)
end
local function check(ok, text)
	if ok then
		passed = passed + 1
	else
		failed = failed + 1
	end
	log((ok and 'PASS ' or 'FAIL ') .. text)
end

local creds = {}
local file = io.open(g_resources.getWorkDir() .. 'mods/lunaris_options_game/creds.txt', 'rb')
if file then
	for line in file:lines() do
		creds[#creds + 1] = (line:gsub('\r$', ''))
	end
	file:close()
end

local function O()
	return modules.client_options
end
local function S()
	return LunarisScreen
end

-- waits (in steps of 250 ms) until test() is true or the time is up, then done(result)
local function waitFor(test, seconds, done)
	local tries = math.floor(seconds * 4)
	local function step()
		local ok = test()
		if ok or tries <= 0 then
			done(ok)
			return
		end
		tries = tries - 1
		scheduleEvent(step, 250)
	end
	step()
end

-- the Sign In card, then the character in our list, then Enter; done(true) once in the game
local questionChecked = false
local function enter(done)
	waitFor(function() return S() and S().showing('login') end, 30, function(ok)
		if not ok then
			check(false, 'the Sign In card shows')
			done(false)
			return
		end
		-- (at the first sign-in: the runner stops the client by force, which leaves a session mark, and the next start
		-- asked "did not close normally: send a report?" over the sign-in. options-game-run.ps1 clears the marks since
		-- client chat 3, 2026-10-07)
		if not questionChecked then
			questionChecked = true
			local question = _G.LunarisReports and LunarisReports.question and LunarisReports.question()
			local asked = question ~= nil and not question:isDestroyed()
			check(not asked, asked and 'the report question shows at the start' or 'no report question at the start')
		end
		S().find('login', 'emailField'):setText(creds[1])
		S().find('login', 'passwordField'):setText(creds[2])
		signalcall(S().find('login', 'loginButton').onClick)
		waitFor(function() return S().showing('chars') end, 20, function(listed)
			if not listed or not S().choose(creds[3]) then
				check(false, 'the character list shows ' .. tostring(creds[3]))
				done(false)
				return
			end
			signalcall(S().find('chars', 'enterButton').onClick)
			waitFor(function() return g_game.isOnline() and g_game.getLocalPlayer() ~= nil end, 30, function(online)
				if not online then
					check(false, 'in the game')
				end
				scheduleEvent(function() done(online) end, 2500)
			end)
		end)
	end)
end

-- A. a step into a wall: a blocked square next to the character (found on the client's map), the character turned the
-- other way first
local DIRS = { North, East, South, West }
local function blockedSide()
	local player = g_game.getLocalPlayer()
	local here = player:getPosition()
	for _, dir in ipairs(DIRS) do
		local tile = g_map.getTile(Position.translatedToDirection(here, dir))
		if tile and not tile:isWalkable() then
			return dir
		end
	end
end

local function opposite(dir)
	return ({ [North] = South, [South] = North, [East] = West, [West] = East })[dir]
end

local function stepInto(dir, done)
	local player = g_game.getLocalPlayer()
	g_game.turn(opposite(dir))
	scheduleEvent(function()
		local before = player:getDirection()
		modules.game_walk.smartWalk(dir)
		scheduleEvent(function()
			done(before, player:getDirection(), player:getPosition())
		end, 900)
	end, 900)
end

local function partA(nextPart)
	local dir = blockedSide()
	if not dir then
		log('A. skipped: no wall next to the character (' .. tostring(g_game.getLocalPlayer():getPosition().x) .. ')')
		nextPart()
		return
	end
	local start = g_game.getLocalPlayer():getPosition()
	O().setOption('alwaysTurnOnWall', true)
	stepInto(dir, function(before, after, pos)
		check(before == opposite(dir) and after == dir and pos.x == start.x and pos.y == start.y, string.format('A. on: a step into the wall turned the character (%d -> %d, wanted %d), no step taken', before, after, dir))
		O().setOption('alwaysTurnOnWall', false)
		stepInto(dir, function(before2, after2)
			check(before2 == opposite(dir) and after2 == before2, string.format('A. off: no turn (%d -> %d)', before2, after2))
			O().setOption('alwaysTurnOnWall', true)
			nextPart()
		end)
	end)
end

-- E. Auto Loot: the server's own setting shown on the Gameplay page; a change goes to the server and comes back
-- confirmed (extended opcode 103, the server's lunaris_autoloot_option.lua); then the setting as it was
local function autoLootBox()
	local page = O().panels and O().panels.gameplay
	return page and page:recursiveGetChildById('autoLootMode')
end

local function partE(nextPart)
	local box = autoLootBox()
	waitFor(function() return box and box:isEnabled() end, 10, function(ready)
		if not ready then
			check(false, 'E. Auto Loot: the server told its setting (is lunaris_autoloot_option.lua loaded?)')
			nextPart()
			return
		end
		local before = box:getCurrentOption().data
		local wanted = before == 'monsters' and 'all' or 'monsters'
		box:setCurrentOptionByData(wanted)
		scheduleEvent(function()
			check(box:getCurrentOption().data == wanted and box:isEnabled(), 'E. Auto Loot: ' .. tostring(before) .. ' -> ' .. tostring(wanted) .. ', confirmed by the server')
			-- (the server takes one change a second)
			scheduleEvent(function()
				box:setCurrentOptionByData(before)
				scheduleEvent(function()
					check(box:getCurrentOption().data == before, 'E. Auto Loot: back to ' .. tostring(before))
					nextPart()
				end, 1500)
			end, 1200)
		end, 1500)
	end)
end

-- B. off: the logout ends the session
local function partB(nextPart)
	O().setOption('stayLoggedIn', false)
	g_game.safeLogout()
	waitFor(function() return not g_game.isOnline() end, 15, function(out)
		scheduleEvent(function()
			check(out and S().showing('login') and not S().showing('chars') and G.sessionKey == nil,
				'B. Stay Logged In off: the logout came back to the Sign In card, the session forgotten')
			O().setOption('stayLoggedIn', true)
			enter(function(ok)
				if ok then
					nextPart()
				else
					OptionsGame.finish()
				end
			end)
		end, 1500)
	end)
end

-- C and D. on, with the Helper's Reconnect: back to the list, and still out 9 seconds later
local function partCD(nextPart)
	local reconnect = g_settings.getBoolean('autoReconnect')
	g_settings.set('autoReconnect', true)
	g_game.safeLogout()
	waitFor(function() return not g_game.isOnline() end, 15, function(out)
		scheduleEvent(function()
			check(out and S().showing('chars'), 'C. Stay Logged In on: the logout came back to the character list')
			scheduleEvent(function()
				check(not g_game.isOnline(), 'D. Reconnect on: the logout was not undone (still out 9 s later)')
				g_settings.set('autoReconnect', reconnect)
				nextPart()
			end, 8000)
		end, 1000)
	end)
end

function OptionsGame.finish()
	g_settings.set('autoReconnect', false)
	log(string.format('DONE %d passed, %d failed', passed, failed))
end

function OptionsGame.init()
	if #creds < 3 then
		return -- not a test run
	end
	g_settings.set('autoReconnect', false)
	scheduleEvent(function()
		enter(function(ok)
			if not ok then
				OptionsGame.finish()
				return
			end
			partA(function()
				partE(function()
					partB(function()
						partCD(OptionsGame.finish)
					end)
				end)
			end)
		end)
	end, 9000)
end

function OptionsGame.terminate()
end
