-- The Lunaris Client as a livestream viewer (the livestream viewer chat, 2026-10-08; the owner's viewer crashed:
-- report LR-QNC2D6, a "known creature" the viewer's client never saw, ProtocolGame::getCreature on a null). Test only,
-- never shipped: deploy/ltc/feasibility/livestream-run.ps1 puts this mod in mods\ with creds.txt and takes both away
-- again, while deploy/tests/ls1_viewer_scene.lua (the server's GOD) streams with Bot Tester 1 and adds each step as a
-- line to the phase file named in creds.txt: "ready <rabbit> <bot 2>", "back <rabbit> <x,y,z>", "relog <bot 2>",
-- "back2 <bot 2> <x,y,z>", "moved <rabbit> <x,y,z>", "leave" (this client logs out: a bot viewer that pings by hand
-- watches alone after it, f06), "ping", "done".
-- This mod signs in as @livestream, enters Bot Tester 1's stream, and checks what the viewer's map holds after each step:
-- at the join nothing about the Rabbit out of the streamer's sight; the Rabbit that comes back (known to the streamer) on
-- its square; Bot Tester 2, logged out at the join and back with the id the streamer's client knew, on its square; the
-- Rabbit again after the streamer's teleport (a full map). Lines "[LSTREAM] PASS/FAIL/NOTE ...", then "[LSTREAM] DONE <p>
-- passed, <f> failed". Without the client fix c13 a client dies at "back" when the engine lacks f05 (the runner reports
-- the crash); with c13 but without f05 the creatures are missing and the log holds "server said that a creature is known,
-- but it's not".
local ANIMAL = 'Rabbit'
LivestreamTest = {}
local T = LivestreamTest
T.passed, T.failed = 0, 0
local finished = false

function T.log(text)
	g_logger.info('[LSTREAM] ' .. text)
end
function T.check(ok, text)
	if ok then
		T.passed = T.passed + 1
	else
		T.failed = T.failed + 1
	end
	T.log((ok and 'PASS ' or 'FAIL ') .. text)
	return ok
end

T.dir = g_resources.getWorkDir() .. 'mods/lunaris_livestream_test/'
local cfg = {}
do
	local file = io.open(T.dir .. 'creds.txt', 'rb')
	if file then
		local lines = {}
		for line in file:lines() do
			lines[#lines + 1] = (line:gsub('\r$', ''))
		end
		file:close()
		cfg = { email = lines[1], password = lines[2], character = lines[3], phaseFile = lines[4] }
	end
end
T.active = cfg.character ~= nil and cfg.character ~= '' and cfg.phaseFile ~= nil and cfg.phaseFile ~= ''

function T.finish()
	if finished then
		return
	end
	finished = true
	T.log(string.format('DONE %d passed, %d failed', T.passed, T.failed))
end

-- calls test every 100 ms until it returns true or seconds run out, then done(ok)
function T.waitFor(test, seconds, done)
	local tries = math.floor(seconds * 10)
	local function step()
		local ok, result = pcall(test)
		ok = ok and result
		if ok or tries <= 0 then
			done(ok and true or false)
			return
		end
		tries = tries - 1
		scheduleEvent(step, 100)
	end
	step()
end

-- the scene's phase file: a line per step, "<word> <number> <number or x,y,z>"; the last line with the word counts
local function readPhase(word)
	local f = io.open(cfg.phaseFile, 'rb')
	if not f then
		return nil
	end
	local text = f:read('*a') or ''
	f:close()
	local found
	for line in text:gmatch('[^\r\n]+') do
		-- (the word up to the first space: "back2" is a word of its own, never "back" and 2)
		local w, rest = line:match('^%s*(%S+)%s*(.*)$')
		if w == word then
			local a, more = rest:match('^(%d+)%s*(.*)$')
			more = more or ''
			local x, y, z = more:match('^(%d+),(%d+),(%d+)')
			found = { word = w, id = tonumber(a), id2 = tonumber(more:match('^(%d+)%s*$')),
				pos = x and { x = tonumber(x), y = tonumber(y), z = tonumber(z) } or nil }
		end
	end
	return found
end

local function waitPhase(word, seconds, done)
	local seen
	T.waitFor(function()
		seen = readPhase(word)
		return seen ~= nil
	end, seconds, function(ok)
		done(ok and seen or nil)
	end)
end

local function describe(creature)
	if not creature then
		return 'no creature'
	end
	local p = creature:getPosition()
	return string.format('%s at %d,%d,%d', creature:getName(), p.x, p.y, p.z)
end

-- the creature with the scene's id is on the viewer's map with its name, on the scene's square (up to `seconds` after the
-- step; the scene holds the animal there, and the player stands still)
local function checkCreature(phase, name, label, seconds, done)
	local creature
	T.waitFor(function()
		creature = g_map.getCreatureById(phase.id)
		if not creature then
			return false
		end
		local p = creature:getPosition()
		return creature:getName() == name and p.x == phase.pos.x and p.y == phase.pos.y and p.z == phase.pos.z
	end, seconds, function(ok)
		T.check(ok, string.format('%s: %s (id %d) is on the viewer\'s map at %d,%d,%d (%s)', label, name, phase.id, phase.pos.x,
			phase.pos.y, phase.pos.z, describe(creature)))
		done()
	end)
end

local function run()
	-- (the scene wrote "ready" before the viewer came: the animal is out of sight and Bot Tester 2 logged out, both known
	-- to the streamer's client)
	waitPhase('ready', 30, function(ready)
		if not T.check(ready ~= nil and ready.id2 ~= nil, 'the scene is ready (the ' .. ANIMAL .. ' out of sight, Bot Tester 2 logged out)') then
			return T.finish()
		end
		-- nothing about a creature the streamer can't see reaches the viewer at the join (f05: it meets it in full when the
		-- streamer sees it again)
		local early = g_map.getCreatureById(ready.id)
		T.check(early == nil, 'at the join the viewer\'s client has nothing on the ' .. ANIMAL .. ' out of the streamer\'s sight (' .. describe(early) .. ')')
		waitPhase('back', 120, function(back)
			if not T.check(back ~= nil and back.pos ~= nil, 'the scene brought the ' .. ANIMAL .. ' back ("back")') then
				return T.finish()
			end
			checkCreature(back, ANIMAL, 'back beside the streamer', 10, function()
				waitPhase('back2', 90, function(back2)
					if not T.check(back2 ~= nil and back2.pos ~= nil, 'Bot Tester 2 logged in again beside the streamer ("back2")') then
						return T.finish()
					end
					checkCreature(back2, 'Bot Tester 2', 'logged in again with the id the streamer\'s client knew', 10, function()
						waitPhase('moved', 60, function(moved)
							if not T.check(moved ~= nil and moved.pos ~= nil, 'the streamer teleported and the ' .. ANIMAL .. ' followed ("moved")') then
								return T.finish()
							end
							local me = g_game.getLocalPlayer()
							local mine = me and me:getPosition()
							T.check(mine and mine.z == moved.pos.z and math.abs(mine.x - moved.pos.x) <= 2 and math.abs(mine.y - moved.pos.y) <= 2,
								string.format('after the streamer\'s teleport the viewer stands with it (viewer at %s, the %s at %d,%d,%d)',
									mine and string.format('%d,%d,%d', mine.x, mine.y, mine.z) or '?', ANIMAL, moved.pos.x, moved.pos.y, moved.pos.z))
							checkCreature(moved, ANIMAL, 'beside the streamer after its teleport', 10, function()
								-- ("done" too: a scene that stopped early has put everything back and asks no more)
								local leave
								T.waitFor(function()
									leave = readPhase('leave') or readPhase('done')
									return leave ~= nil
								end, 60, function()
									T.check(leave ~= nil and leave.word == 'leave', 'the scene asks this viewer to leave ("leave")')
									pcall(g_game.safeLogout)
									T.waitFor(function() return not g_game.isOnline() end, 15, function(ok)
										T.check(ok, 'the viewer logs out')
										T.finish()
									end)
								end)
							end)
						end)
					end)
				end)
			end)
		end)
	end)
end

-- ------------------------------------------------------------------ the sign-in (by script: the stream is what is tested)
local function pickCharacter(tries)
	local screen = _G.LunarisScreen
	if screen and screen.showing and screen.showing('chars') then
		if not screen.choose(cfg.character) then
			T.check(false, 'character list: ' .. cfg.character .. ' (the streamer) is in it')
			return T.finish()
		end
		scheduleEvent(function()
			screen.find('chars', 'enterButton').onClick()
		end, 2000)
		return
	end
	if tries > 60 then
		T.check(false, 'the character list was shown')
		return T.finish()
	end
	scheduleEvent(function()
		pickCharacter(tries + 1)
	end, 500)
end
local function signIn(tries)
	local screen = _G.LunarisScreen
	if not (screen and screen.showing and screen.showing('login')) then
		if tries > 60 then
			T.check(false, 'the login screen was shown')
			return T.finish()
		end
		scheduleEvent(function()
			signIn(tries + 1)
		end, 500)
		return
	end
	screen.find('login', 'emailField'):setText(cfg.email)
	screen.find('login', 'passwordField'):setText(cfg.password)
	screen.find('login', 'loginButton').onClick()
	pickCharacter(0)
end

local started = false
local function onGameStart()
	if started then
		return
	end
	started = true
	T.log('NOTE entered the stream')
	scheduleEvent(run, 1500)
end
local handlers = { onGameStart = onGameStart }

function T.init()
	if not T.active then
		return
	end
	T.log('NOTE the test is loaded')
	g_settings.set('autoReconnect', false)
	connect(g_game, handlers)
	scheduleEvent(function()
		signIn(0)
	end, 4000)
end

function T.terminate()
	disconnect(g_game, handlers)
end
