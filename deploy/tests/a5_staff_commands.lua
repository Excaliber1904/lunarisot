-- A5 (2026-10-01): dangerous staff commands, called as the god does (t.capture loads each script without registering
-- it). Game.setGameState, the webhook and the server save are recorded, not done. Needs 1 bot
-- (run.ps1 -Bots 1 -Seconds 40 a5_staff_commands).
--   /closeserver: "save" starts the daily save with its warnings (it shut down at once), unknown words do nothing (any
--     word closed the server), "maintenance" works spelled right; no word still closes.
--   /setflag, /removeflag: change a flag for the whole group, so they only act with ", group".
--   /addskill: a negative, zero or fractional amount adds nothing (a negative level amount was a huge gain).
--   /simraid: missing or zero values answer with the usage (0 values froze the server); a real run ends.
return function(t)
	local god, bot = t.player, Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end

	local messages = {}
	local realText, realCancel = Player.sendTextMessage, Player.sendCancelMessage
	Player.sendTextMessage = function(self, kind, text, ...)
		if self:getId() == god:getId() and type(text) == "string" then
			messages[#messages + 1] = text
		end
		return realText(self, kind, text, ...)
	end
	Player.sendCancelMessage = function(self, text, ...)
		if self:getId() == god:getId() and type(text) == "string" then
			messages[#messages + 1] = text
		end
		return realCancel(self, text, ...)
	end
	local states, saves = {}, 0
	local realSetState, realWebhook, realSaveStart = Game.setGameState, Webhook.sendMessage, GlobalServerSaveStart
	Game.setGameState = function(state)
		states[#states + 1] = state
	end
	Webhook.sendMessage = function() end
	GlobalServerSaveStart = function()
		saves = saves + 1
		return 5
	end
	local function restore()
		Player.sendTextMessage, Player.sendCancelMessage = realText, realCancel
		Game.setGameState, Webhook.sendMessage, GlobalServerSaveStart = realSetState, realWebhook, realSaveStart
	end

	local ok, err = pcall(function()
		local function last()
			return messages[#messages] or "(nothing)"
		end

		-- /closeserver
		local close = t.capture("data/scripts/talkactions/god/close_server.lua")[1]
		close.onSay(god, "/closeserver", "open")
		t.check(#states == 0 and saves == 0 and last():find("Unknown word, nothing done.", 1, true) == 1, "/closeserver open: nothing done (" .. last() .. ")")
		close.onSay(god, "/closeserver", "save")
		t.check(#states == 0 and saves == 1 and last():find("Server save in 5 minute(s)", 1, true) == 1, "/closeserver save: the daily save with warnings, no shutdown now (" .. last() .. ")")
		close.onSay(god, "/closeserver", "Maintenance")
		t.check(states[1] == GAME_STATE_MAINTAIN, "/closeserver maintenance: maintenance mode")
		close.onSay(god, "/closeserver", "maintainance")
		t.check(states[2] == GAME_STATE_MAINTAIN, "/closeserver maintainance (old spelling): maintenance mode")
		close.onSay(god, "/closeserver", "")
		t.check(states[3] == GAME_STATE_CLOSED and last() == "Server is now closed.", "/closeserver: closed")
		close.onSay(god, "/closeserver", "shutdown")
		t.check(states[4] == GAME_STATE_SHUTDOWN, "/closeserver shutdown: shut down")

		-- /setflag, /removeflag (HasInfiniteSoul: harmless for the test bot's group for a moment)
		t.capture("data/scripts/talkactions/god/flags.lua")
		local name = bot:getName()
		t.check(not bot:hasFlag(HasInfiniteSoul), "the bot's group has no HasInfiniteSoul")
		god:talkactionSetFlag(name .. ", HasInfiniteSoul")
		t.check(not bot:hasFlag(HasInfiniteSoul) and last():find("Nothing done: flag HasInfiniteSoul belongs to the group", 1, true) == 1, "/setflag without ', group': nothing done (" .. last() .. ")")
		god:talkactionSetFlag(name .. ", HasInfiniteSoul, group")
		t.check(bot:hasFlag(HasInfiniteSoul), "/setflag ..., group: set")
		god:talkactionRemoveFlag(name .. ", HasInfiniteSoul")
		t.check(bot:hasFlag(HasInfiniteSoul) and last():find("Nothing done", 1, true) == 1, "/removeflag without ', group': nothing done")
		god:talkactionRemoveFlag(name .. ", HasInfiniteSoul, group")
		t.check(not bot:hasFlag(HasInfiniteSoul), "/removeflag ..., group: removed")

		-- /addskill
		local addSkill = t.capture("data/scripts/talkactions/god/add_skill.lua")[1]
		local experience, level, sword = bot:getExperience(), bot:getLevel(), bot:getSkillLevel(SKILL_SWORD)
		for _, amount in ipairs({ "-5", "0", "1.5" }) do
			addSkill.onSay(god, "/addskill", name .. ", level, " .. amount)
			addSkill.onSay(god, "/addskill", name .. ", sword, " .. amount)
			t.check(bot:getExperience() == experience and bot:getSkillLevel(SKILL_SWORD) == sword and last():find("The amount must be a whole number", 1, true) == 1,
				string.format("/addskill level/sword %s: nothing added (level %d, %s)", amount, bot:getLevel(), last()))
		end
		addSkill.onSay(god, "/addskill", name .. ", level, 1")
		t.check(bot:getLevel() == level + 1, "/addskill level 1: one level (" .. level .. " -> " .. bot:getLevel() .. ")")
		bot:removeExperience(bot:getExperience() - experience, false)
		t.check(bot:getExperience() == experience, "the bot's experience is back")

		-- /simraid
		local sim = t.capture("data/scripts/talkactions/god/raids.lua")
		local simraid
		for _, c in ipairs(sim) do
			for _, call in ipairs(c.args) do
				if call == "/simraid" then
					simraid = c
				end
			end
		end
		local before = os.clock()
		simraid.onSay(god, "/simraid", "0,0,0")
		t.check(last():find("Usage: /simraid", 1, true) == 1, "/simraid 0,0,0: usage, no endless loop (" .. last() .. ")")
		simraid.onSay(god, "/simraid", "")
		t.check(last():find("Usage: /simraid", 1, true) == 1, "/simraid without values: usage")
		simraid.onSay(god, "/simraid", "0,0.01,0.0001")
		local seconds = os.clock() - before
		t.check(seconds < 3, string.format("/simraid with tiny chances ends within its 2 s budget (%.2f s): %s", seconds, last()))
	end)
	restore()
	if not ok then
		t.check(false, "Lua error: " .. tostring(err))
	end
	t.done()
end
