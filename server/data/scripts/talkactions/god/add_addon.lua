local addaddon = TalkAction("/addaddon")

-- TibiaOT (A5): "all" used a fixed list that missed 10 outfits of outfits.xml; now every looktype in outfits.xml
local function allLooktypes()
	local file = io.open(CORE_DIRECTORY .. "/XML/outfits.xml", "r")
	local xml = file and file:read("*a") or ""
	if file then
		file:close()
	end
	local looktypes = {}
	for looktype in xml:gmatch('<outfit[^>]-%slooktype="(%d+)"') do
		looktypes[#looktypes + 1] = tonumber(looktype)
	end
	return looktypes
end

function addaddon.onSay(player, words, param)
	-- Create log
	logCommand(player, words, param)

	if param == "" then
		player:sendCancelMessage("Command param required.")
		return true
	end

	local split = param:split(",")
	if #split < 3 then
		player:sendCancelMessage("Usage: /addaddon <player name>, <looktype or 'all'>, <value>")
		return true
	end

	local playerName = split[1]
	local target = Player(playerName)

	if not target then
		player:sendCancelMessage("Player not found.")
		return true
	end

	local addonParam = string.trim(split[2])
	local addonValue = tonumber(string.trim(split[3]))

	if not addonValue or addonValue < 0 or addonValue > 3 then
		player:sendCancelMessage("Invalid addon value. It should be between 0 and 3.")
		return true
	end

	if addonParam == "all" then
		local looktypes = allLooktypes()
		if #looktypes == 0 then
			player:sendCancelMessage("Could not read " .. CORE_DIRECTORY .. "/XML/outfits.xml.")
			return true
		end
		for _, looktype in ipairs(looktypes) do
			target:addOutfitAddon(looktype, addonValue)
		end

		target:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("%s has added addon %d to all your looktypes.", player:getName(), addonValue))
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("You have successfully added addon %d to all looktypes of player %s.", addonValue, target:getName()))
	else
		local looktype = tonumber(addonParam)
		if not looktype then
			player:sendCancelMessage("Invalid looktype.")
			return true
		end

		target:addOutfitAddon(looktype, addonValue)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("Addon %d for looktype %d set for player %s.", addonValue, looktype, target:getName()))
		target:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("%s has added addon %d for looktype %d to you.", player:getName(), addonValue, looktype))
	end
	return true
end

addaddon:separator(" ")
addaddon:groupType("god")
addaddon:register()
