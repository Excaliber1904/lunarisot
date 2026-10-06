-- The deep check, part 3 (phase "restart"): the client was closed with its window's close button and started again;
-- what a player set must still be there. Loaded last: it starts the steps (deep_lib.lua's T.init).
local T = DeepTest
if not T then
	return
end
if T.active and T.PHASE == 'restart' then
	local S = function() return LunarisScreen end
	local state = T.loadState()
	-- (deep_login.lua signed in again: the character list shows)
	T.add(function()
		local size = g_window.getSize()
		T.check(tonumber(state.width) == size.width and tonumber(state.height) == size.height,
			string.format('the window came back at the size it was closed at (%dx%d; it was %sx%s)', size.width, size.height, tostring(state.width), tostring(state.height)))
		for key, value in pairs(state) do
			local option = key:match('^option:(.+)$')
			if option then
				local now = modules.client_options.getOption(option)
				T.check(tostring(now) == value, string.format('the option "%s" is still %s (%s)', option, value, tostring(now)))
			end
		end
		T.nextStep()
	end)
	T.add(function()
		local row = T.rowOf(T.NAMES[1])
		T.act('click', T.middle(row), function() return T.chosenName() == T.NAMES[1] end, 3, 'a click chooses ' .. T.NAMES[1])
	end)
	T.add(function()
		T.act('key', 'enter', function() return g_game.isOnline() and g_game.getLocalPlayer() ~= nil end, 30, 'Enter: in the game again')
	end)
	T.add(function()
		scheduleEvent(T.nextStep, 3000)
	end)
	T.add(function()
		if T.restartGameChecks then
			T.restartGameChecks(state)
		end
		T.nextStep()
	end)
	T.addShot('r1-in-game-again')
	T.add(function()
		T.act('key', 'ctrl+l', function() return not g_game.isOnline() and S().showing('chars') end, 15, 'Ctrl+L logs out')
	end)
	T.add(function()
		T.act('click', T.middle(S().find('chars', 'logoutButton')), function() return S().showing('login') end, 10, 'the back arrow: the login screen')
	end)
end
T.init()
