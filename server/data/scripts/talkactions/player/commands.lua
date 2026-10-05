-- TibiaOT: !commands lists the player commands, grouped, each with what it does (Canary's version printed the bare
-- names of every registered command, most without a description). Commands this list does not know are added at the
-- end under "Other", so a new command is never missing; staff also see their own commands there.
-- Layout as !serverinfo: Title Case headings, a blank line between entries, lines of at most 30 letters.
-- each description fits on one line under its command (a table gives more lines)
local groups = {
	{
		"Information",
		{
			{ "!serverinfo", "Rates and rules." },
			{ "!events", { "Events, boosts and raids.", "Now and coming up." } },
			{ "!online", "Who is playing." },
			{ "!uptime", "Uptime and next server save." },
			{ "!time", "Time in the game world." },
		},
	},
	{
		"Hunting",
		{
			{ "!hunt", { "Your Moon Hunts and rank.", "Orion gives the hunts." } },
			{ "!autoloot on|all|off", { "Loot kills automatically.", "all: bosses too." }, configKeys.AUTOLOOT },
			{ "!bless", "Buy missing blessings." },
			{ "!aol", "Buy an amulet of loss." },
			{ "!flask on|off", { "on: empty flasks vanish.", "off: you keep them." } },
			{ "!refill", { "Refill rings and amulets", "for silver tokens." } },
		},
	},
	{
		"Bank",
		{
			{ "!balance", "Your bank balance." },
			{ "!deposit <amount|all>", "Put gold in the bank." },
			{ "!withdraw <amount>", "Take gold from the bank." },
			{ "!transfer <name>, <amount>", "Send gold to someone." },
		},
	},
	{
		"Guild Leaders",
		{
			{ "!b <message>", { "Message all members online.", "Leader and vice-leaders." } },
			{ "!outfit", { "Give members your colours.", "Leader, every 5 minutes." } },
		},
	},
	{
		"Fair Play",
		{
			{ "!report <name>, <reason>", { "Report a bot or cheater.", "Only the team sees it." } },
		},
	},
	{
		"More",
		{
			{ "!hiddenshop on|off", { "on: NPC sell lists show", "only the items you carry." } },
			{ "!livestream help", "Stream your game (lvl " .. configManager.getNumber(configKeys.LIVESTREAM_CASTER_MIN_LEVEL) .. "+)." },
			{ "!checktaint", "Your Soul War taint level." },
			{ "!emote on|off", "Show spells as emotes.", configKeys.EMOTE_SPELLS },
			{ "!checkvip", "Your VIP status.", function() -- LunarisOT VIP (data/libs/systems/vip.lua)
		return VipPerks and VipPerks.enabled
	end },
		},
	},
}-- registered but not useful here (house commands replaced by the Cyclopedia auctions, disabled rewards, aliases)
-- (!here only answers a team check, which names it)
local hidden = { ["!buyhouse"] = true, ["!sellhouse"] = true, ["!leavehouse"] = true, ["!reward"] = true, ["!vip"] = true, ["!commands"] = true, ["!here"] = true }

function TibiaOTCommandsText(player)
	local lines = { "Player Commands", "Say them in the chat." }
	local function describe(text)
		for _, line in ipairs(type(text) == "table" and text or { text }) do
			lines[#lines + 1] = "  " .. line
		end
	end
	local known = {}
	for _, group in ipairs(groups) do
		local shown = false
		for _, entry in ipairs(group[2]) do
			known[entry[1]:match("^(%S+)")] = true
			-- entry[3]: a config key that must be on, or a function that says whether to show it
			local enabled = not entry[3]
			if type(entry[3]) == "function" then
				enabled = entry[3]() and true or false
			elseif entry[3] then
				enabled = configManager.getBoolean(entry[3])
			end
			if enabled then
				if not shown then
					lines[#lines + 1] = ""
					lines[#lines + 1] = group[1]
					shown = true
				end
				lines[#lines + 1] = ""
				lines[#lines + 1] = entry[1]
				describe(entry[2])
			end
		end
	end
	local groupId = player:getGroup():getId()
	local others = {}
	for _, talkaction in pairs(Game.getTalkActions()) do
		local name = talkaction:getName()
		local groupType = talkaction:getGroupType()
		-- a talkaction registered with several words is named "!a, !b"; only words starting with ! (players) or /
		-- (staff) are commands: a talkaction that listens to ordinary speech (An Ancient Feud's door phrase) is not
		local listed, words = false, {}
		for word in name:gmatch("[^,%s]+") do
			listed = listed or known[word] or hidden[word]
			if word:match("^[!/]") then
				words[#words + 1] = word
			end
		end
		if groupType ~= 0 and groupType <= groupId and not listed and #words > 0 then
			others[#others + 1] = table.concat(words, ", ")
		end
	end
	if #others > 0 then
		table.sort(others)
		lines[#lines + 1] = ""
		lines[#lines + 1] = "Other"
		for _, name in ipairs(others) do
			lines[#lines + 1] = ""
			lines[#lines + 1] = name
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
