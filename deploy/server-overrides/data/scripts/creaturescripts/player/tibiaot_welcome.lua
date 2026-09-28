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

function TibiaOTWelcome.window(player)
	local window = ModalWindow({
		title = "Welcome to " .. SERVER_NAME,
		message = TibiaOTWelcome.message(player),
	})
	window:addButton("Let's go!", function(p)
		return true
	end)
	window:addButton("Rates", function(p)
		p:showTextDialog(34266, TibiaOTServerInfoText(p))
		return true
	end)
	window:addButton("Help", function(p)
		p:showTextDialog(639, TibiaOTCommandsText(p))
		return true
	end)
	window:setDefaultEnterButton(1)
	window:setDefaultEscapeButton(1)
	return window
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

function welcome.onLogin(player)
	if player:getLastLoginSaved() ~= 0 or player:getGroup():getAccess() then
		return true
	end
	player:sendTextMessage(MESSAGE_LOGIN, TibiaOTWelcome.reminder())
	-- after the outfit window login.lua opens on a first login
	addEvent(function(playerId)
		local p = Player(playerId)
		if p then
			TibiaOTWelcome.window(p):sendToPlayer(p)
		end
	end, 3000, player:getId())
	return true
end

welcome:register()
