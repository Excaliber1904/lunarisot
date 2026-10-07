-- The deep check, phase "cancel": a login to the game cancelled while it connects must leave the client running (client
-- chat's deep check, 2026-10-05). OTClient 4.1's Connection::connect gave its address lookup and its first timer a bare
-- pointer to the connection: a cancel destroyed the connection, the lookup's answer then ran on it and threw
-- (shared_from_this on a dead object) inside the network poll, which runs in the same task as all of the client's Lua,
-- so that task ended and the client froze on its last picture (cxx/c8-connect-lifetime.diff). This phase starts and
-- cancels logins at once, many times and at a few delays, to a port nobody listens on (127.0.0.1:7999: the game server
-- is never touched), then checks that the client's events still run and its screen still moves. Scripted on purpose:
-- the race is shorter than any real input (a real Enter reached it through the character list's key-down, fixed in
-- screen.lua; a player's held key or Cancel during a slow address lookup still can).
local T = DeepTest
if not T or not T.active or T.PHASE ~= 'cancel' then
	return
end

local ROUNDS = 24
local DELAYS = { -1, 0, 0, 5, 20, 60 } -- -1: in the same event as the login; 0: the next event
local started, cancelled, errors = 0, 0, {}
local function round(n, done)
	if n > ROUNDS then
		done()
		return
	end
	local delay = DELAYS[(n - 1) % #DELAYS + 1]
	local ok, err = pcall(g_game.loginWorld, 'cancel-test', '', 'LunarisOT', '127.0.0.1', 7999, 'Nobody', '', '')
	if not ok then
		errors[#errors + 1] = 'login: ' .. tostring(err)
	else
		started = started + 1
	end
	local function cancel()
		local okCancel, errCancel = pcall(g_game.cancelLogin)
		if okCancel then
			cancelled = cancelled + 1
		else
			errors[#errors + 1] = 'cancel: ' .. tostring(errCancel)
		end
		-- (the next round after the network had time to answer, so every kind of late answer comes)
		scheduleEvent(function() round(n + 1, done) end, 250)
	end
	if delay < 0 then
		cancel()
	else
		scheduleEvent(cancel, delay)
	end
end

T.add(function()
	T.waitFor(function()
		return LunarisScreen ~= nil and LunarisScreen.showing('login') and rootWidget:getChildById('launchOverlay') == nil
	end, 60, function(ok)
		T.check(ok, 'the login screen shows')
		T.nextStep()
	end)
end)
T.add(function()
	round(1, function()
		T.check(started == ROUNDS and cancelled == ROUNDS, string.format('%d logins started and cancelled while connecting (%d, %d)', ROUNDS, started, cancelled))
		for _, e in ipairs(errors) do
			T.log('NOTE ' .. e)
		end
		-- (a message box an answer may have left: closed, as a player would)
		scheduleEvent(T.nextStep, 2000)
	end)
end)
T.add(function()
	local box = T.messageBox()
	T.log('NOTE after the cancels: ' .. (box and ('a message box: "' .. T.boxText(box) .. '"') or 'no message box') .. '; online ' .. tostring(g_game.isOnline()))
	T.check(not g_game.isOnline(), 'no login went through')
	-- the client's events still run (this step is one) and its screen still moves (the boosted creature walks)
	local walker = LunarisScreen.find('login', 'boostedCreature')
	T.request('moving', T.rectArgs(walker), function(ok, result)
		T.check(ok and (tonumber(result) or 0) >= 2, 'the client still draws (' .. tostring(result) .. ' different pictures in a second)')
		T.nextStep()
	end)
end)
T.add(function()
	local fired = false
	scheduleEvent(function() fired = true end, 300)
	T.waitFor(function() return fired end, 3, function(ok)
		T.check(ok, 'the client\'s timed events still run after the cancels')
		T.nextStep()
	end)
end)

-- A Protocol that connects again must close the connection it replaces (client chat 2, 2026-10-07; cxx/c10): OTClient
-- 4.1's Protocol::connect only overwrote it, and since c8 the old connection lived on and still called onConnect (and
-- onError) on the same Protocol. Two connects in a row to the runner's silent port (it takes connections and never
-- answers): one onConnect with the fix, two without it. Scripted: no game protocol connects twice by itself today.
T.add(function()
	T.request('silent', '', function(ok, answer)
		local port = tonumber(answer)
		if not T.check(ok and port ~= nil, 'the runner opened a silent port (' .. tostring(answer) .. ')') then
			T.nextStep()
			return
		end
		local protocol = Protocol.create()
		local connects, errors = 0, 0
		protocol.onConnect = function() connects = connects + 1 end
		protocol.onError = function() errors = errors + 1 end
		protocol:connect('127.0.0.1', port)
		protocol:connect('127.0.0.1', port)
		-- (both connections reach the port within milliseconds; two seconds for every late callback)
		scheduleEvent(function()
			T.check(connects == 1, string.format('a Protocol that connects twice hears from one connection only (%d onConnect, %d onError)', connects, errors))
			T.check(protocol:isConnected(), 'its second connection is the one that stays')
			protocol:disconnect()
			T.nextStep()
		end, 2000)
	end)
end)
