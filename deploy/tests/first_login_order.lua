-- The first login's order (client chat 2, 2026-10-07; the owner, 2026-10-06: "do welcome first"). A new character
-- gets the welcome first (tibiaot_welcome.lua) and Customise Character when the welcome is closed; before, login.lua
-- opened Customise Character at once and the welcome came over it 3 seconds later. Every button of the welcome opens
-- Customise Character ("Rates" and "Help" with their text on top). A staff character gets Customise Character at once
-- and no welcome; a returning character gets neither, unless it logged out with the welcome still open: then the
-- welcome again, and Customise Character after it. A relog within the second brings one welcome, an unanswered welcome
-- stays one in the ModalWindows helper's list, and an older welcome script left loaded never stops a login.
-- The test runs login.lua's and tibiaot_welcome.lua's real login events from both datapack copies, each pair in a
-- sandbox of its own (setfenv): stand-in players, the windows and timers recorded, nothing sent, nothing written to
-- the database or to the server's globals. No bots.
--   run.ps1 -Seconds 20 first_login_order
local DEPLOY = (os.getenv("TIBIAOT_TEST_DIR"):gsub("/[^/]+$", ""))
local COPIES = {
	{ name = "server", dir = "data/scripts/creaturescripts/player/" },
	{ name = "server-overrides", dir = DEPLOY .. "/server-overrides/data/scripts/creaturescripts/player/" },
}
local RATES_ITEM, HELP_ITEM = 34266, 639

local function readFile(path)
	local file = io.open(path, "rb")
	if not file then
		return nil
	end
	local text = file:read("*a")
	file:close()
	return text
end

-- one world for one copy: the two scripts loaded into a sandbox, their login events, the stand-in players, the timers
-- the scripts start and everything the players were sent, in order
local function newWorld(copy, withWelcome)
	local world = { events = {}, players = {}, timers = {}, stopped = {}, nextTimer = 0, sent = {}, errors = {}, nextId = 0x7F000000 }
	local realModalWindow = ModalWindow
	local env = setmetatable({}, { __index = _G })
	env._G = setmetatable({ OnExerciseTraining = {}, NextUseStaminaTime = {}, NextUseXpStamina = {}, NextUseConcoctionTime = {} }, { __index = _G })
	env.CreatureEvent = function(name)
		local event = { register = function() return true end }
		world.events[name] = event
		return event
	end
	env.addEvent = function(fn, delay, ...)
		world.nextTimer = world.nextTimer + 1
		world.timers[#world.timers + 1] = { id = world.nextTimer, fn = fn, delay = tonumber(delay) or 0, args = { ... } }
		return world.nextTimer
	end
	env.stopEvent = function(id)
		world.stopped[id] = true
		return true
	end
	env.Player = function(id)
		return world.players[id]
	end
	-- the real ModalWindow helper (buttons, defaults); the sending is recorded instead, and the window is kept in the
	-- sandbox's own list by the player's id, as the helper's sendToPlayer keeps it in ModalWindows
	env.ModalWindows = {}
	env.ModalWindow = function(options)
		local window = realModalWindow(options)
		window.sendToPlayer = function(self, player)
			world.sent[#world.sent + 1] = { who = player:getName(), what = "welcome", window = self }
			world.nextWindow = (world.nextWindow or 0) + 1
			env.ModalWindows[player:getId()] = env.ModalWindows[player:getId()] or {}
			env.ModalWindows[player:getId()][world.nextWindow] = self
			return true
		end
		return window
	end
	env.db = {
		storeQuery = function()
			return false
		end,
		query = function()
			return true
		end,
		asyncQuery = function()
			return true
		end,
	}
	env.Game = setmetatable({ getPlayerAccountId = function() return 0 end }, { __index = Game })
	env.getPlayerName = function(player)
		return player:getName()
	end
	env.DailyReward = { init = function() end }
	env.GetDailyRewardLastServerSave = function()
		return 0
	end
	env.TibiaOTEventsLoginLines = function()
		return {}
	end
	env.TibiaOTServerInfoText = function()
		return "the rates"
	end
	env.TibiaOTCommandsText = function()
		return "the commands"
	end
	env.logger = setmetatable({
		error = function(text, ...)
			world.errors[#world.errors + 1] = text .. " " .. table.concat({ ... }, " ")
		end,
	}, { __index = function() return function() end end })

	-- (without the welcome script, the server's own TibiaOTWelcome must not show through the sandbox)
	if not withWelcome then
		env.TibiaOTWelcome = false
	end
	local files = withWelcome and { "tibiaot_welcome.lua", "login.lua" } or { "login.lua" }
	for _, name in ipairs(files) do
		local source = readFile(copy.dir .. name)
		if not source then
			return nil, "no file " .. copy.dir .. name
		end
		local chunk, err = loadstring(source, "=" .. copy.name .. "/" .. name)
		if not chunk then
			return nil, err
		end
		setfenv(chunk, env)
		local ok, runErr = pcall(chunk)
		if not ok then
			return nil, runErr
		end
	end
	world.env = env
	return world
end

-- a stand-in player: what the login events ask and send (anything else answers nothing)
local function newPlayer(world, name, lastLogin, access)
	world.nextId = world.nextId + 1
	local kv = {}
	local player = { name = name, lastLogin = lastLogin, access = access, id = world.nextId }
	local function sent(what)
		world.sent[#world.sent + 1] = { who = name, what = what }
	end
	local methods = {
		getName = function() return name end,
		getId = function(self) return self.id end,
		getGuid = function() return 0 end,
		-- (the second quality backlog chat, 2026-10-15: login.lua reads the recruiter by the account's id since 96774a4b)
		getAccountId = function() return 1 end,
		getLevel = function() return 8 end,
		getTown = function() return { getName = function() return "Thais" end } end,
		getLastLoginSaved = function(self) return self.lastLogin end,
		getGroup = function(self)
			return { getAccess = function() return self.access end, getId = function() return self.access and 6 or 1 end }
		end,
		getVocation = function()
			return { getPromotion = function() return nil end, getDemotion = function() return nil end }
		end,
		isPremium = function() return false end,
		isPromoted = function() return false end,
		getRewardList = function() return {} end,
		getSex = function() return 0 end,
		hasOutfit = function() return true end,
		updateBaseXpGain = function() return 0 end,
		getFinalBonusStamina = function() return 0 end,
		getOutfit = function() return { lookType = 128, lookAddons = 0 } end,
		inBossFight = function() return nil end,
		kv = function()
			return {
				scoped = function(_, scope)
					kv[scope] = kv[scope] or {}
					local values = kv[scope]
					return {
						get = function(_, key) return values[key] end,
						set = function(_, key, value) values[key] = value return true end,
						remove = function(_, key) values[key] = nil return true end,
					}
				end,
			}
		end,
		sendOutfitWindow = function() sent("outfit") end,
		showTextDialog = function(_, itemId) sent("text " .. tostring(itemId)) end,
		sendTextMessage = function(_, _, text)
			if tostring(text):find("!serverinfo", 1, true) then
				sent("reminder")
			end
		end,
	}
	setmetatable(player, { __index = function(_, key)
		return methods[key] or function() return nil end
	end })
	return player
end

-- a login: both login events in Canary's order (it keeps them by event name: PlayerLoginGlobal, then TibiaOTWelcome),
-- or the other way round
local function login(world, player, welcomeFirst)
	world.players[player.id] = player
	local order = { "PlayerLoginGlobal", "TibiaOTWelcome" }
	if welcomeFirst then
		order = { "TibiaOTWelcome", "PlayerLoginGlobal" }
	end
	for _, name in ipairs(order) do
		local event = world.events[name]
		if event then
			local ok, err = pcall(event.onLogin, player)
			if not ok then
				world.errors[#world.errors + 1] = name .. ": " .. tostring(err)
			end
		end
	end
end

-- the timers started so far, in time order (each one once)
local function runTimers(world)
	local due = world.timers
	world.timers = {}
	for i, timer in ipairs(due) do
		timer.order = i
	end
	table.sort(due, function(a, b)
		return a.delay < b.delay or (a.delay == b.delay and a.order < b.order)
	end)
	for _, timer in ipairs(due) do
		if not world.stopped[timer.id] then
			local ok, err = pcall(timer.fn, unpack(timer.args))
			if not ok then
				world.errors[#world.errors + 1] = "timer: " .. tostring(err)
			end
		end
	end
end

-- how many welcomes the helper's list keeps for a player
local function keptWelcomes(world, player)
	local n = 0
	for _, window in pairs(world.env.ModalWindows[player.id] or {}) do
		if window.title and window.title:find("^Welcome to ") then
			n = n + 1
		end
	end
	return n
end

local function logout(world, player)
	world.players[player.id] = nil
	if player.lastLogin == 0 then
		player.lastLogin = os.time() - 60
	end
end

-- what a player was sent from entry `from` on, as one line ("welcome, outfit")
local function sentTo(world, player, from)
	local list = {}
	for i = from or 1, #world.sent do
		if world.sent[i].who == player.name then
			list[#list + 1] = world.sent[i].what
		end
	end
	return table.concat(list, ", ")
end

local function lastWelcome(world, player)
	for i = #world.sent, 1, -1 do
		if world.sent[i].who == player.name and world.sent[i].what == "welcome" then
			return world.sent[i].window
		end
	end
	return nil
end

local function press(world, player, label)
	local window = lastWelcome(world, player)
	local button = window and window.buttons[label]
	if not button then
		return false
	end
	local ok, err = pcall(button.callback, player, button, {})
	if not ok then
		world.errors[#world.errors + 1] = "button " .. label .. ": " .. tostring(err)
	end
	return true
end

return function(t)
	for _, copy in ipairs(COPIES) do
		local tag = copy.name .. ": "

		-- 1. a new character, logins in Canary's order and the other way round
		for _, welcomeFirst in ipairs({ false, true }) do
			local world, err = newWorld(copy, true)
			if not t.check(world ~= nil, tag .. "the two scripts load in a sandbox" .. (err and (" (" .. tostring(err) .. ")") or "")) then
				break
			end
			local how = welcomeFirst and " (the welcome's login event first)" or ""
			local p = newPlayer(world, "New Lunarian", 0, false)
			login(world, p, welcomeFirst)
			t.check(sentTo(world, p) == "reminder", tag .. "a first login: no window at once, the welcome's line in the chat" .. how .. " [" .. sentTo(world, p) .. "]")
			runTimers(world)
			t.check(sentTo(world, p) == "reminder, welcome", tag .. "a moment later the welcome, alone" .. how .. " [" .. sentTo(world, p) .. "]")
			local window = lastWelcome(world, p)
			if window then
				local enter, escape = window.buttons[window.defaultEnterButton], window.buttons[window.defaultEscapeButton]
				t.check(enter and enter.name == "Let's go!" and escape and escape.name == "Let's go!", tag .. "Enter and Escape are \"Let's go!\"")
			end
			local mark = #world.sent
			press(world, p, "Let's go!")
			t.check(sentTo(world, p, mark + 1) == "outfit", tag .. "\"Let's go!\" opens Customise Character, once" .. how .. " [" .. sentTo(world, p, mark + 1) .. "]")
			logout(world, p)
			mark = #world.sent
			login(world, p, welcomeFirst)
			runTimers(world)
			t.check(sentTo(world, p, mark + 1) == "", tag .. "the next login: no welcome, no Customise Character" .. how .. " [" .. sentTo(world, p, mark + 1) .. "]")
			t.check(#world.errors == 0, tag .. "no errors" .. how .. " [" .. table.concat(world.errors, " | ") .. "]")
		end

		-- 2. "Rates" and "Help": Customise Character, and the text on top of it
		for _, case in ipairs({ { label = "Rates", item = RATES_ITEM }, { label = "Help", item = HELP_ITEM } }) do
			local world = newWorld(copy, true)
			if world then
				local p = newPlayer(world, "Reader " .. case.label, 0, false)
				login(world, p)
				runTimers(world)
				local mark = #world.sent
				press(world, p, case.label)
				t.check(sentTo(world, p, mark + 1) == "outfit, text " .. case.item, tag .. "\"" .. case.label .. "\" opens Customise Character with its text on top [" .. sentTo(world, p, mark + 1) .. "]")
				logout(world, p)
				mark = #world.sent
				login(world, p)
				runTimers(world)
				t.check(sentTo(world, p, mark + 1) == "", tag .. "after \"" .. case.label .. "\" the next login brings nothing [" .. sentTo(world, p, mark + 1) .. "]")
			end
		end

		-- 3. a new character who logs out with the welcome still open: the welcome again, then Customise Character
		local world = newWorld(copy, true)
		if world then
			local p = newPlayer(world, "Quick Leaver", 0, false)
			login(world, p)
			runTimers(world)
			logout(world, p)
			local mark = #world.sent
			login(world, p)
			t.check(sentTo(world, p, mark + 1) == "", tag .. "relog with the welcome unanswered: no window at once [" .. sentTo(world, p, mark + 1) .. "]")
			runTimers(world)
			t.check(sentTo(world, p, mark + 1) == "welcome", tag .. "then the welcome again [" .. sentTo(world, p, mark + 1) .. "]")
			mark = #world.sent
			press(world, p, "Let's go!")
			t.check(sentTo(world, p, mark + 1) == "outfit", tag .. "and \"Let's go!\" opens Customise Character [" .. sentTo(world, p, mark + 1) .. "]")
			logout(world, p)
			mark = #world.sent
			login(world, p)
			runTimers(world)
			t.check(sentTo(world, p, mark + 1) == "", tag .. "the login after that brings nothing [" .. sentTo(world, p, mark + 1) .. "]")

			-- 4. a character who leaves before the welcome comes: nothing sent, no error; it comes at the next login
			local gone = newPlayer(world, "Gone Early", 0, false)
			login(world, gone)
			logout(world, gone)
			mark = #world.sent
			runTimers(world)
			t.check(sentTo(world, gone, mark + 1) == "", tag .. "the welcome is not sent to a player who left [" .. sentTo(world, gone, mark + 1) .. "]")
			login(world, gone)
			runTimers(world)
			t.check(sentTo(world, gone, mark + 1) == "welcome", tag .. "it comes at the next login [" .. sentTo(world, gone, mark + 1) .. "]")

			-- 4b. a relog within the second (the first session's timer would find the new session): one welcome
			local quick = newPlayer(world, "Quick Relog", 0, false)
			mark = #world.sent
			login(world, quick)
			logout(world, quick)
			login(world, quick)
			runTimers(world)
			t.check(sentTo(world, quick, mark + 1) == "reminder, welcome", tag .. "a relog within the second: one welcome [" .. sentTo(world, quick, mark + 1) .. "]")

			-- 4c. a welcome never answered over three logins: the ModalWindows helper keeps one for the player, not three
			local silent = newPlayer(world, "Never Answers", 0, false)
			for _ = 1, 3 do
				login(world, silent)
				runTimers(world)
				logout(world, silent)
			end
			t.check(keptWelcomes(world, silent) == 1, tag .. "a welcome never answered, three logins: the helper's list keeps one (" .. keptWelcomes(world, silent) .. ")")

			-- 5. staff: Customise Character at once, no welcome; a returning player: nothing
			local staff = newPlayer(world, "New Gamemaster", 0, true)
			mark = #world.sent
			login(world, staff)
			runTimers(world)
			t.check(sentTo(world, staff, mark + 1) == "outfit", tag .. "a staff character's first login: Customise Character at once, no welcome [" .. sentTo(world, staff, mark + 1) .. "]")
			local old = newPlayer(world, "Old Hand", os.time() - 86400, false)
			login(world, old)
			runTimers(world)
			t.check(sentTo(world, old) == "", tag .. "a returning player: nothing [" .. sentTo(world, old) .. "]")
			t.check(#world.errors == 0, tag .. "no errors [" .. table.concat(world.errors, " | ") .. "]")

			-- 6. a welcome that fails still lets the player choose an outfit, and says why in the log
			world.env.TibiaOTWelcome.message = function()
				error("a test failure")
			end
			local unlucky = newPlayer(world, "Unlucky One", 0, false)
			login(world, unlucky)
			runTimers(world)
			t.check(sentTo(world, unlucky) == "reminder, outfit", tag .. "a welcome that fails: Customise Character instead [" .. sentTo(world, unlucky) .. "]")
			t.check(#world.errors == 1 and world.errors[1]:find("Unlucky One", 1, true) ~= nil, tag .. "and one error line naming the player [" .. table.concat(world.errors, " | ") .. "]")
		end

		-- 7. without the welcome script (a broken load), login.lua opens Customise Character itself
		local alone = newWorld(copy, false)
		if alone then
			local p = newPlayer(alone, "Lonely Lunarian", 0, false)
			login(alone, p)
			runTimers(alone)
			t.check(sentTo(alone, p) == "outfit", tag .. "login.lua alone: Customise Character at a first login [" .. sentTo(alone, p) .. "]")
		end

		-- 7b. an older welcome script still loaded (a reload that failed half way leaves its table): no error, and the
		-- outfit window at once (an error in a login event refuses the login)
		local stale = newWorld(copy, false)
		if stale then
			stale.env.TibiaOTWelcome = {}
			local p = newPlayer(stale, "Stale Table", 0, false)
			login(stale, p)
			runTimers(stale)
			t.check(sentTo(stale, p) == "outfit" and #stale.errors == 0,
				tag .. "an older welcome table: Customise Character at once, no error [" .. sentTo(stale, p) .. "; " .. table.concat(stale.errors, " | ") .. "]")
		end
	end
	t.done()
end
