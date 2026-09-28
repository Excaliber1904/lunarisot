-- TibiaOT: the welcome window on a character's first login (new characters start at level 8 in Thais, Carlin or
-- Venore with their vocation's gear, send_first_items.lua). Short and in plain words: three things that make this
-- world different, then what to do first (where to hunt from the starting town), with buttons that open the rates
-- (!serverinfo) and the commands (!commands). A line in the chat log keeps the pointers after the window is closed.
-- The client sizes the window to the longest line and does not wrap, so lines are broken by hand (about 50 letters).
TibiaOTLinks = TibiaOTLinks or { discord = "" }

TibiaOTWelcome = {
	-- where a level 8 character can start hunting, by starting town (real map)
	firstHunt = {
		["Thais"] = { "Hunt the rats in the Thais sewers first,", "then the wolves and trolls outside the city." },
		["Carlin"] = { "Hunt the rats in the Carlin sewers first,", "then the trolls and wolves outside the city." },
		["Venore"] = { "Hunt the swamp trolls around Venore first." },
	},
	defaultHunt = { "Hunt the monsters just outside the city first." },
}

local function times(rate)
	return rate == math.floor(rate) and string.format("%d", rate) or string.format("%.1f", rate)
end

function TibiaOTWelcome.message(player)
	local lines = {}
	local add = function(text)
		lines[#lines + 1] = text
	end
	add("Welcome, " .. player:getName() .. "!")
	add("")
	add("What makes this world special:")
	add("")
	local rate = getRateFromTable(experienceStages, player:getLevel(), configManager.getNumber(configKeys.RATE_EXPERIENCE))
	add("- Fast levelling: " .. times(rate) .. " times the normal experience,")
	local lowLevel = configManager.getNumber(configKeys.LOW_LEVEL_BONUS_EXP)
	if lowLevel > 0 and player:getLevel() <= 50 then
		add("  plus " .. lowLevel .. "% extra until level 50.")
	end
	local blessLevel = configManager.getNumber(configKeys.ADVENTURERSBLESSING_LEVEL) - 1
	if blessLevel > player:getLevel() then
		add("- A safe start: until level " .. blessLevel .. " you keep all your")
		add("  items when you die.")
	end
	if Game.getWorldType() == WORLD_TYPE_NO_PVP then
		add("- No player killing: nobody can attack you here.")
	end
	add("")
	add("Your first steps:")
	add("")
	local town = player:getTown()
	local hunt = TibiaOTWelcome.firstHunt[town and town:getName() or ""] or TibiaOTWelcome.defaultHunt
	for i, text in ipairs(hunt) do
		add((i == 1 and "1. " or "   ") .. text)
	end
	if configManager.getBoolean(configKeys.AUTOLOOT) then
		add("2. Say !autoloot on and your loot goes straight")
		add("   into your backpack.")
		add("3. Need help? Say !commands at any time.")
	else
		add("2. Need help? Say !commands at any time.")
	end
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
	window:addButton("Rates & rules", function(p)
		p:showTextDialog(34266, TibiaOTServerInfoText(p))
		return true
	end)
	window:addButton("Commands", function(p)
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
