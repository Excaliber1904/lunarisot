-- TibiaOT: the welcome window on a character's first login (new characters start at level 8 in Thais, Carlin or
-- Venore with their vocation's gear, send_first_items.lua). Short and in plain words: three things that make this
-- world different, then what to do first (where to hunt from the starting town), with buttons that open the rates
-- (!serverinfo) and the commands (!commands). A line in the chat log keeps the pointers after the window is closed.
-- The 15.11 client wraps this window's text at about 30-34 letters (proportional font) and cuts button labels after
-- about 9, so every line is broken by hand at MAX_LINE letters (a wrapped line would lose its indent) and the buttons
-- are short. Checked on the client 2026-09-28.
TibiaOTLinks = TibiaOTLinks or { discord = "" }

TibiaOTWelcome = {
	MAX_LINE = 30,
	-- a first hunt near each starting town for a fresh level 8 (real map): at this server's rates rats are outgrown in
	-- minutes, so they are only the easy option
	firstHunt = {
		["Thais"] = { "Hunt wolves and trolls", "near Thais. Rats in the", "sewers are an easy start." },
		["Carlin"] = { "Hunt wolves and trolls", "near Carlin. Rats in the", "sewers are an easy start." },
		["Venore"] = { "Hunt the swamp trolls", "around Venore." },
	},
	defaultHunt = { "Hunt the monsters just", "outside the city." },
}

local function times(rate)
	return rate == math.floor(rate) and string.format("%d", rate) or string.format("%.1f", rate)
end

function TibiaOTWelcome.message(player)
	local lines = {}
	local add = function(text)
		lines[#lines + 1] = text
	end
	-- one blank line between points and around the headings, so the window reads as short blocks
	add("Welcome, " .. player:getName() .. "!")
	add("")
	add("What You Get")
	add("")
	local rate = getRateFromTable(experienceStages, player:getLevel(), configManager.getNumber(configKeys.RATE_EXPERIENCE))
	local lowLevel = configManager.getNumber(configKeys.LOW_LEVEL_BONUS_EXP)
	add("- Fast levelling: " .. times(rate) .. " times")
	if lowLevel > 0 and player:getLevel() <= 50 then
		add("  the normal experience, and")
		add("  " .. lowLevel .. "% more until level 50.")
	else
		add("  the normal experience.")
	end
	local blessLevel = configManager.getNumber(configKeys.ADVENTURERSBLESSING_LEVEL) - 1
	if blessLevel > player:getLevel() then
		add("")
		add("- A safe start: all blessings")
		add("  free until level " .. blessLevel .. ", so you")
		add("  keep your items if you die.")
	end
	if Game.getWorldType() == WORLD_TYPE_NO_PVP then
		add("")
		add("- No player killing: nobody")
		add("  can attack you here.")
	end
	add("")
	add("Your First Steps")
	add("")
	local town = player:getTown()
	local hunt = TibiaOTWelcome.firstHunt[town and town:getName() or ""] or TibiaOTWelcome.defaultHunt
	for i, text in ipairs(hunt) do
		add((i == 1 and "1. " or "   ") .. text)
	end
	local step = 2
	if configManager.getBoolean(configKeys.AUTOLOOT) then
		add("")
		add("2. Say !autoloot on to loot")
		add("   your kills automatically.")
		step = 3
	end
	add("")
	add(step .. ". Stuck? Say !commands.")
	return table.concat(lines, "\n")
end

-- The welcome comes first, then Customise Character (the owner, 2026-10-06: "do welcome first"; client chat 2). Every
-- button closes the welcome and opens the outfit window; "Rates" and "Help" show their text on top of it, to read
-- first. Enter is "Let's go!", and Escape too, in both clients (the Lunaris Client gave Escape to the last button,
-- "Help", when Enter had the same one, until client chat 3's modaldialog-escape.diff, 2026-10-07, the owner's choice).
-- Until a button is pressed the character keeps a mark (its KV, saved
-- with it): a player who logs out with the welcome still open gets it again at the next login, and Customise Character
-- after it (Canary opens the outfit window only at the very first login). A staff character gets no welcome:
-- login.lua opens its outfit window at once, as before.
TibiaOTWelcome.KV_SCOPE = "lunaris-welcome"

function TibiaOTWelcome.pending(player)
	return player:kv():scoped(TibiaOTWelcome.KV_SCOPE):get("pending") == true
end

-- whether a first login's outfit window waits for the welcome (login.lua asks)
function TibiaOTWelcome.takesOutfitWindow(player)
	return player:getLastLoginSaved() == 0 and not player:getGroup():getAccess()
end

-- the welcome is done: Customise Character, once
function TibiaOTWelcome.finish(player)
	player:kv():scoped(TibiaOTWelcome.KV_SCOPE):remove("pending")
	player:sendOutfitWindow()
end

function TibiaOTWelcome.window(player)
	local window = ModalWindow({
		title = "Welcome to " .. SERVER_NAME,
		message = TibiaOTWelcome.message(player),
	})
	window.tibiaotWelcome = true -- (found again in the ModalWindows helper's list: TibiaOTWelcome.show)
	window:addButton("Let's go!", function(p)
		TibiaOTWelcome.finish(p)
		return true
	end)
	window:addButton("Rates", function(p)
		TibiaOTWelcome.finish(p)
		p:showTextDialog(34266, TibiaOTServerInfoText(p))
		return true
	end)
	window:addButton("Help", function(p)
		TibiaOTWelcome.finish(p)
		p:showTextDialog(639, TibiaOTCommandsText(p))
		return true
	end)
	window:setDefaultEnterButton(1)
	window:setDefaultEscapeButton(1)
	return window
end

-- sends the welcome. The ModalWindows helper keeps every window it sent until it is answered, by the player's id, which
-- stays the same from one session to the next: a welcome of an earlier session that was never answered goes, so there
-- is one at most
function TibiaOTWelcome.show(player)
	local open = ModalWindows and ModalWindows[player:getId()]
	if open then
		for id, window in pairs(open) do
			if type(window) == "table" and window.tibiaotWelcome then
				open[id] = nil
			end
		end
	end
	TibiaOTWelcome.window(player):sendToPlayer(player)
end

-- the line left in the chat log (Server Log) for later
function TibiaOTWelcome.reminder()
	local text = "Welcome to " .. SERVER_NAME .. "! Say !serverinfo for the rates and rules, and !commands for help."
	local website = configManager.getString(configKeys.URL)
	if website ~= "" then
		text = text .. " News and guides: " .. website
	end
	if (TibiaOTLinks.discord or "") ~= "" then
		text = text .. " Discord: " .. TibiaOTLinks.discord
	end
	return text
end

local welcome = CreatureEvent("TibiaOTWelcome")

-- the welcome's timer by player id: a relog within the second stops the first one (it would find the new session, which
-- starts its own); each entry goes when its timer runs
local welcomeEvents = {}

-- (the second quality backlog chat, 2026-10-15; finding (7), lesson L70: a Lua error in any login event refuses the
-- login, CreatureEvents::playerLogin; so the welcome's login runs under pcall, with TibiaOTWelcome looked up when it
-- runs, and each distinct failure is logged once a start or reload (at most 20), with what was left undone)
local loggedErrors, loggedCount = {}, 0

local function guardedCall(player, undone, fn, ...)
	local ok, result = false, "its library is not loaded"
	if type(fn) == "function" then
		ok, result = pcall(fn, ...)
	end
	local text = undone .. ": " .. tostring(result)
	if not ok and not loggedErrors[text] and loggedCount <= 20 then
		loggedErrors[text] = true
		loggedCount = loggedCount + 1
		if loggedCount > 20 then
			logger.error("[TibiaOTWelcome] more errors of these events are not logged until the next start or reload")
		else
			logger.error("[TibiaOTWelcome] {} for {}: {} (each distinct error is logged once until the next start or reload)", undone, player:getName(), tostring(result))
		end
	end
	return ok, result
end

local function welcomeAtLogin(player)
	if player:getGroup():getAccess() then
		return
	end
	local first = player:getLastLoginSaved() == 0
	if not first and not TibiaOTWelcome.pending(player) then
		return
	end
	if first then
		player:kv():scoped(TibiaOTWelcome.KV_SCOPE):set("pending", true)
		player:sendTextMessage(MESSAGE_LOGIN, TibiaOTWelcome.reminder())
	end
	-- (a moment after the login, with the game screen up; the outfit window follows the welcome, TibiaOTWelcome.finish;
	-- a welcome that fails still lets the player choose an outfit)
	local playerId = player:getId()
	if welcomeEvents[playerId] then
		stopEvent(welcomeEvents[playerId])
	end
	welcomeEvents[playerId] = addEvent(function(id)
		welcomeEvents[id] = nil
		local p = Player(id)
		if not p then
			return
		end
		local ok, err = pcall(TibiaOTWelcome.show, p)
		if not ok then
			logger.error("[TibiaOTWelcome] the welcome could not be shown to {}: {}", p:getName(), tostring(err))
			TibiaOTWelcome.finish(p)
		end
	end, 1000, playerId)
end

-- the outfit window when the welcome failed at a first login (login.lua leaves it to the welcome then)
local function outfitWindowInstead(player)
	if player:getLastLoginSaved() == 0 and not player:getGroup():getAccess() then
		player:sendOutfitWindow()
	end
end

function welcome.onLogin(player)
	if not guardedCall(player, "the welcome was not shown", welcomeAtLogin, player) then
		guardedCall(player, "the outfit window was not opened instead of the welcome", outfitWindowInstead, player)
	end
	return true
end

welcome:register()
