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

	local info = TibiaOTServerInfoText(bot)
	for _, want in ipairs({ "Experience by level: 1-8 x50, 9-50 x80, 51-100 x60", "401-500 x8, 501-600 x5.6", "1401+ x1", "Skills by skill level: 0-80 x10, 81-100 x7, 101-120 x4, 121+ x2", "Magic level: 0-80 x10, 81-100 x7, 101-120 x4, 121-130 x3, 131+ x2", "Loot x1", "Up to level 50: +50% experience", "Your rates now: experience x80", "Optional PvP", "Premium account: free for everyone", "+20% / +30% / +60% / +100%", "all free up to level 50", "1 minute per 2 minutes", "7 points per day of account age", "rent every 7 days", "7 days without logging in", "Auctions last 3 days", "every day at 06:00" }) do
		t.check(info:find(want, 1, true) ~= nil, "!serverinfo: " .. want)
	end
	t.log("!serverinfo:\n" .. info)

	local commands = TibiaOTCommandsText(bot)
	for _, want in ipairs({ "!serverinfo - ", "!uptime - ", "!autoloot on|all|off - ", "!b <message> - ", "!outfit - ", "!bless - " }) do
		t.check(commands:find(want, 1, true) ~= nil, "!commands lists " .. want:match("^(%S+)"))
	end
	t.check(commands:find("!buyhouse", 1, true) == nil and commands:find("\n/", 1, true) == nil and commands:find("!vip", 1, true) == nil and commands:find("Other:", 1, true) == nil, "!commands leaves out !buyhouse, VIP (off) and staff commands, and every player command is described")
	t.log("!commands:\n" .. commands)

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
