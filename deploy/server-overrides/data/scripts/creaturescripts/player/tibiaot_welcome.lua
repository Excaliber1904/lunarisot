-- TibiaOT: a welcome window on a character's first login (new characters start at level 8 in Thais, Carlin or Venore
-- with their vocation's gear, send_first_items.lua): the rates that matter now, the free blessings, the world type,
-- the commands to know and where to find the website (and Discord, once TibiaOTLinks.discord is set).
TibiaOTLinks = TibiaOTLinks or { discord = "" }

local function rateText(level)
	local rate = getRateFromTable(experienceStages, level, configManager.getNumber(configKeys.RATE_EXPERIENCE))
	return (rate == math.floor(rate)) and string.format("x%d", rate) or string.format("x%.1f", rate)
end

function TibiaOTWelcomeText(player)
	local lines = {
		"Welcome to " .. SERVER_NAME .. ", " .. player:getName() .. "!",
		"",
		"Experience: " .. rateText(player:getLevel()) .. " at your level, +" .. configManager.getNumber(configKeys.LOW_LEVEL_BONUS_EXP) .. "% more up to level 50. Loot is x" .. configManager.getNumber(configKeys.RATE_LOOT) .. " (the normal rate).",
	}
	local blessLevel = configManager.getNumber(configKeys.ADVENTURERSBLESSING_LEVEL) - 1
	if blessLevel > 0 then
		lines[#lines + 1] = "Until level " .. blessLevel .. " you have every blessing for free: no items lost when you die."
	end
	if Game.getWorldType() == WORLD_TYPE_NO_PVP then
		lines[#lines + 1] = "This is an Optional PvP world: other players cannot attack you."
	end
	lines[#lines + 1] = ""
	lines[#lines + 1] = "Say in the chat:"
	lines[#lines + 1] = "  !serverinfo - all rates and rules"
	lines[#lines + 1] = "  !commands - every player command"
	if configManager.getBoolean(configKeys.AUTOLOOT) then
		lines[#lines + 1] = "  !autoloot on - loot your kills automatically"
	end
	lines[#lines + 1] = "  !online - who is playing"
	local website = configManager.getString(configKeys.URL)
	if website ~= "" or (TibiaOTLinks.discord or "") ~= "" then
		lines[#lines + 1] = ""
	end
	if website ~= "" then
		lines[#lines + 1] = "Website: " .. website
	end
	if (TibiaOTLinks.discord or "") ~= "" then
		lines[#lines + 1] = "Discord: " .. TibiaOTLinks.discord
	end
	lines[#lines + 1] = ""
	lines[#lines + 1] = "Have fun!"
	return table.concat(lines, "\n")
end

local welcome = CreatureEvent("TibiaOTWelcome")

function welcome.onLogin(player)
	if player:getLastLoginSaved() ~= 0 or player:getGroup():getAccess() then
		return true
	end
	-- after the outfit window login.lua opens on a first login
	addEvent(function(playerId)
		local p = Player(playerId)
		if p then
			p:popupFYI(TibiaOTWelcomeText(p))
		end
	end, 3000, player:getId())
	return true
end

welcome:register()
