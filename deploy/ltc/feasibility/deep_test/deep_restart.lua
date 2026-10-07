-- The deep check, part 3 (phase "restart"): the client was closed with its window's close button and started again;
-- what a player set must still be there. Loaded last: it starts the steps (deep_lib.lua's T.init).
local T = DeepTest
if not T then
	return
end
if T.active and T.PHASE == 'restart' then
	local S = function() return LunarisScreen end
	local state = T.loadState()
	-- in the game again: the action bar slot keeps its spell and hotkey
	T.restartGameChecks = function(saved)
		-- (phase minimap) the minimap's mark is still there, with its icon and words
		local mx, my, mz, icon, markWords = tostring(saved.minimapmark or ''):match('^(%d+),(%d+),(%d+)|(%d+)|(.+)$')
		if mx then
			local mm = modules.game_minimap.getMiniMapUi()
			local flag = mm and mm:getFlag({ x = tonumber(mx), y = tonumber(my), z = tonumber(mz) })
			T.check(flag ~= nil and tonumber(flag.icon) == tonumber(icon) and flag.description == markWords,
				string.format('the minimap\'s mark at %s,%s,%s is still there, its icon and words kept (%s, %s)', mx, my, mz, tostring(flag and flag.icon), tostring(flag and flag.description)))
		end
		local slotId, words = tostring(saved.actionbar or ''):match('^([%d%.]+)=(.+)$')
		if not slotId then
			T.log('NOTE no action bar slot was set in the game phase')
			return
		end
		local bars = modules.game_actionbar and modules.game_actionbar.actionBars
		local slot = bars and bars[1] and bars[1].tabBar and bars[1].tabBar:getChildById(slotId)
		local cache = slot and slot.cache
		T.check(cache ~= nil and cache.isSpell and cache.param == words and tostring(cache.hotkey or ''):find('F6', 1, true) ~= nil,
			string.format('action bar slot %s still holds "%s" on F6 (%s, %s)', slotId, words, tostring(cache and cache.param), tostring(cache and cache.hotkey)))
	end
	-- (deep_login.lua signed in again: the character list shows)
	T.add(function()
		local size = g_window.getSize()
		local dw, dh = size.width - (tonumber(state.width) or 0), size.height - (tonumber(state.height) or 0)
		-- (OTClient's WIN32Window builds the client rect from Windows' exclusive right and bottom as if they were
		-- inclusive: a restored window comes back 1 px larger; recorded in the tracker, not changed: D65)
		T.check(math.abs(dw) <= 1 and math.abs(dh) <= 1,
			string.format('the window came back at the size it was closed at (%dx%d; it was %sx%s)', size.width, size.height, tostring(state.width), tostring(state.height)))
		if dw ~= 0 or dh ~= 0 then
			T.finding(string.format('the window came back %+d x %+d px (OTClient\'s off-by-one in WIN32Window::getClientRect)', dw, dh))
		end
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
