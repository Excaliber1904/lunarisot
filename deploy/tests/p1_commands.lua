-- Phase 1: player commands. !serverinfo (the rates page, built from the live settings), !commands (described list),
-- !uptime, guild !b (leader/vice-leaders, 30 s per guild) and guild !outfit (leader, colours only, 5 min per guild).
-- The guild commands run through their real handlers with a stand-in guild; !outfit dresses a real bot. Needs 1 bot.
local function fakePlayer(name, id, guildLevel, guild)
	local p = { messages = {}, cancels = {} }
	function p.getName()
		return name
	end
	function p.getId()
		return id
	end
	function p.getGuild()
		return guild
	end
	function p.getGuildLevel()
		return guildLevel
	end
	function p.isInGhostMode()
		return false
	end
	function p.getOutfit()
		return { lookType = 128, lookHead = 11, lookBody = 22, lookLegs = 33, lookFeet = 44, lookAddons = 0 }
	end
	function p.sendTextMessage(_, _, text)
		p.messages[#p.messages + 1] = text
	end
	function p.sendCancelMessage(_, text)
		p.cancels[#p.cancels + 1] = text
	end
	return p
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end

	-- both windows: Title Case headings, blank lines between sections, no line over 30 letters
	local function longest(text)
		local n = 0
		for line in text:gmatch("[^\n]+") do
			n = math.max(n, #line)
		end
		return n
	end

	local info = TibiaOTServerInfoText(bot)
	for _, want in ipairs({ "LunarisOT: Rates and Rules\n\nExperience\nLevel 1-8: 50x\nLevel 9-50: 80x\nLevel 51-100: 60x", "Level 401-500: 8x\nLevel 501-600: 5.6x", "Level 1401+: 1x\nPlus 50% until level 50.\nPlus 5% while you stream\n(!livestream, level 200+).\n\nSkills\nSkill 0-80: 10x", "Skill 121+: 2x\n\nMagic Level\nLevel 0-80: 10x", "Level 121-130: 3x\nLevel 131+: 2x\n\nLoot and Respawn\nLoot: 1x (normal)", "Your Rates Right Now\nExperience: 80x\nMagic level: 10x\nAll fighting skills: 10x", "World\nOptional PvP\nNobody can attack you\n(except in arenas).\nPremium: free for everyone.", "Premium: free for everyone.\n\nSpells\nEvery spell of your vocation\n  is yours at its level.\nNo teacher, no gold.\nWheel of Destiny and quest\n  spells are still earned.\n\nParty", "1 vocation: +20%\n2 vocations: +30%\n3 vocations: +60%\n4 or 5 vocations: +100%", "Blessings\nAll free until level 50.", "Stamina\nFull: 42 hours\nFirst 3 hours: +50% exp\nUnder 14 hours: half exp\nUnder 14 hours: no loot\nOffline: +1 minute per 3\n(after the first 10 min.)\nIn safe zones: +1 per 2 min.", "1 point per 30 days\n+1 per 30 days of VIP\nTop: +50% at 24 points", "Houses\nRent: weekly, from your bank\nUnpaid for 7 days: lost\nOffline for 7 days: lost\n(VIP: 10 days)\nAuctions: 3 days", "VIP\n10% more experience\nExercise 10% faster\n+10 health and +20 mana\nevery 3 seconds\nHouse: 10 days offline\nCelestial Avenger outfit\nand 3 VIP-only mounts\n+2.5% critical hit chance\nFamiliar: +25% damage\nHenricus: all 7 blessings,\nno surcharge\n+8% weapon proficiency\nGift of Life, Avatar spells:\n-20% cooldown\nImbuements pause in\nprotection zones\nFirst in the login queue\nBuy: store or website\nYou: no VIP", "Server Save\nDaily at 06:00 EDT\nThe server restarts then." }) do
		t.check(info:find(want, 1, true) ~= nil, "!serverinfo: " .. want:gsub("\n", " / "))
	end
	t.check(longest(info) <= 30, "!serverinfo: no line over 30 letters (" .. longest(info) .. ")")
	t.log("!serverinfo:\n" .. info)

	local commands = TibiaOTCommandsText(bot)
	for _, want in ipairs({ "Player Commands\nSay them in the chat.\n\nInformation\n\n!serverinfo\n  Rates and rules.", "\n!uptime\n  Uptime and next server save.\n", "Hunting\n\n!hunt\n  Your Moon Hunts and rank.\n  Orion gives the hunts.\n\n!autoloot on|all|off\n  Loot kills automatically.\n  all: bosses too.\n", "Bank\n\n!balance", "Guild Leaders\n\n!b <message>\n  Message all members online.\n  Leader and vice-leaders.\n\n!outfit\n  Give members your colours.\n  Leader, every 5 minutes.", "\n!outfit\n", "\n!bless\n", "\n!checkvip\n  Your VIP status." }) do
		t.check(commands:find(want, 1, true) ~= nil, "!commands: " .. want:gsub("\n", " / "))
	end
	t.check(longest(commands) <= 30, "!commands: no line over 30 letters (" .. longest(commands) .. ")")
	t.check(commands:find("!buyhouse", 1, true) == nil and commands:find("\n/", 1, true) == nil and commands:find("Other", 1, true) == nil, "!commands leaves out !buyhouse and staff commands, and every player command is described")
	t.log("!commands:\n" .. commands)
	-- staff see their own commands under "Other": only words starting with ! or / (a talkaction that listens to ordinary
	-- speech, such as An Ancient Feud's door phrase "The ...", is not a command)
	local other = TibiaOTCommandsText(t.player):match("\nOther\n(.*)$") or ""
	local stray = {}
	for line in other:gmatch("[^\n]+") do
		if not line:match("^[!/]") then
			stray[#stray + 1] = line
		end
	end
	t.check(other ~= "" and #stray == 0, "!commands for staff: every line under Other is a ! or / command" .. (#stray > 0 and (" (not: " .. table.concat(stray, " | ") .. ")") or ""))
	local uptime = TibiaOTUptimeText()
	t.check(uptime:match("has been online for %d+ h %d+ min%.") ~= nil and uptime:find("Next server save at 06:00", 1, true) ~= nil, "!uptime: " .. uptime)

	local handlers = {}
	for _, object in ipairs(t.capture("data/scripts/talkactions/player/tibiaot_commands.lua")) do
		handlers[object.args[1]] = object
	end
	local members = {}
	local guild = {
		getId = function()
			return 999999
		end,
		getName = function()
			return "Test Guild"
		end,
		getMembersOnline = function()
			return members
		end,
	}
	local leader = fakePlayer("Leader", 1, 3, guild)
	local vice = fakePlayer("Vice", 2, 2, guild)
	local member = fakePlayer("Member", 3, 1, guild)
	local loner = fakePlayer("Loner", 4, 0, nil)
	members = { leader, vice, member }

	local b = handlers["!b"].onSay
	b(loner, "!b", "hi")
	t.check(loner.cancels[1] == "You are not in a guild.", "!b without a guild is refused")
	b(member, "!b", "hi")
	t.check(member.cancels[1] and member.cancels[1]:find("Only the guild leader and vice-leaders", 1, true) ~= nil, "!b by a plain member is refused")
	b(vice, "!b", string.rep("x", 201))
	t.check(vice.cancels[1] and vice.cancels[1]:find("too long", 1, true) ~= nil, "!b over 200 letters is refused")
	b(vice, "!b", "  boss at 20:00  ")
	t.check(member.messages[1] == "[Test Guild] Vice: boss at 20:00" and leader.messages[1] == member.messages[1], "!b by a vice-leader reaches every member (" .. tostring(member.messages[1]) .. ")")
	b(leader, "!b", "again")
	t.check(leader.cancels[1] and leader.cancels[1]:find("next message in", 1, true) ~= nil and #member.messages == 1, "a second !b within 30 seconds is refused")

	local outfit = handlers["!outfit"].onSay
	local original = bot:getOutfit()
	members = { leader, bot }
	outfit(vice, "!outfit", "")
	t.check(vice.cancels[#vice.cancels] and vice.cancels[#vice.cancels]:find("Only the guild leader can set", 1, true) ~= nil, "!outfit by a vice-leader is refused")
	outfit(leader, "!outfit", "")
	local now = bot:getOutfit()
	t.check(now.lookHead == 11 and now.lookBody == 22 and now.lookLegs == 33 and now.lookFeet == 44, "!outfit gave the leader's colours to the bot")
	t.check(now.lookType == original.lookType and now.lookAddons == original.lookAddons, "the bot kept its own outfit and addons")
	t.check(leader.messages[#leader.messages] == "Your outfit colours were given to 1 guild member online.", "the leader is told how many were dressed")
	outfit(leader, "!outfit", "")
	t.check(leader.cancels[#leader.cancels] and leader.cancels[#leader.cancels]:find("again in", 1, true) ~= nil, "a second !outfit within 5 minutes is refused")
	bot:setOutfit(original)
	t.done()
end
