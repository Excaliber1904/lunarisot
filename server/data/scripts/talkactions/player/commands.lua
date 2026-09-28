-- TibiaOT: !commands lists the player commands with what they do (Canary's version printed the bare names of every
-- registered command, most without a description). Commands this list does not know are added at the end, so a new
-- command is never missing; staff also see their own commands there.
local described = {
	{ "!serverinfo", "rates and rules" },
	{ "!online", "who is playing" },
	{ "!uptime", "how long the server has been online, and the next server save" },
	{ "!autoloot on|all|off", "loot the monsters you kill automatically (all = bosses too)", configKeys.AUTOLOOT },
	{ "!bless", "buy the blessings you are missing" },
	{ "!aol", "buy an amulet of loss" },
	{ "!balance", "your bank balance" },
	{ "!deposit <amount|all>", "put gold into the bank" },
	{ "!withdraw <amount>", "take gold out of the bank" },
	{ "!transfer <name>, <amount>", "send gold from your bank to another character" },
	{ "!flask on|off", "whether used potions leave an empty flask" },
	{ "!refill", "recharge rings and amulets for silver tokens" },
	{ "!hiddenshop on|off", "hide items you cannot sell from NPC trade windows" },
	{ "!livestream help", "stream your game to viewers (level " .. configManager.getNumber(configKeys.LIVESTREAM_CASTER_MIN_LEVEL) .. "+)" },
	{ "!time", "the time in the game world" },
	{ "!emote on|off", "show your spells as emotes", configKeys.EMOTE_SPELLS },
	{ "!checkvip", "your VIP status", configKeys.VIP_SYSTEM_ENABLED },
	{ "!checktaint", "your Soul War taint level" },
	{ "!b <message>", "guild leader and vice-leaders: a message to every guild member online" },
	{ "!outfit", "guild leader: your outfit colours for every guild member online (every 5 minutes)" },
}
-- registered but not useful here (house commands replaced by the Cyclopedia auctions, disabled rewards, aliases)
local hidden = { ["!buyhouse"] = true, ["!sellhouse"] = true, ["!leavehouse"] = true, ["!reward"] = true, ["!vip"] = true, ["!commands"] = true }

function TibiaOTCommandsText(player)
	local lines = { "Player commands (say them in the chat):", "" }
	local known = {}
	for _, entry in ipairs(described) do
		local words = entry[1]:match("^(%S+)")
		known[words] = true
		if not entry[3] or configManager.getBoolean(entry[3]) then
			lines[#lines + 1] = entry[1] .. " - " .. entry[2]
		end
	end
	local groupId = player:getGroup():getId()
	local others = {}
	for _, talkaction in pairs(Game.getTalkActions()) do
		local name = talkaction:getName()
		local groupType = talkaction:getGroupType()
		-- a talkaction registered with several words is named "!a, !b"
		local listed = false
		for word in name:gmatch("[^,%s]+") do
			listed = listed or known[word] or hidden[word]
		end
		if groupType ~= 0 and groupType <= groupId and not listed then
			local description = talkaction:getDescription()
			others[#others + 1] = description ~= "" and (name .. " " .. description) or name
		end
	end
	if #others > 0 then
		table.sort(others)
		lines[#lines + 1] = ""
		lines[#lines + 1] = "Other:"
		for _, text in ipairs(others) do
			lines[#lines + 1] = text
		end
	end
	return table.concat(lines, "\n")
end

local commands = TalkAction("!commands")

function commands.onSay(player, words, param)
	player:showTextDialog(639, TibiaOTCommandsText(player))
	return true
end

commands:setDescription("[Usage]: !commands to see each command with its description")
commands:groupType("normal")
commands:register()
