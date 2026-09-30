-- Phase 3 #9: /botcheck <name> and !here (AntiBot.startCheck / answerCheck / finishCheck in
-- data/libs/systems/anti_bot.lua, talkactions/gm/tibiaot_botcheck.lua, talkactions/player/here.lua). The god checks
-- Bot Tester 1 three times with a 4-second limit: answered with !here; not answered while gaining experience (review
-- flag); not answered while idle (only recorded). Also the refusals and !here without a check. Cleans up. Needs 1 bot.
local function checkRow(id)
	local row
	local resultId = db.storeQuery("SELECT `answered_at`, `outcome`, `exp_during`, `gm_id` FROM `lunaris_bot_checks` WHERE `id` = " .. id)
	if resultId then
		row = { answered = Result.getNumber(resultId, "answered_at"), outcome = Result.getString(resultId, "outcome"), exp = Result.getNumber(resultId, "exp_during"), gm = Result.getNumber(resultId, "gm_id") }
		Result.free(resultId)
	end
	return row
end

local function flagOf(guid)
	local row
	local resultId = db.storeQuery("SELECT `level`, `reason` FROM `lunaris_bot_flags` WHERE `kind` = 'botcheck' AND `player_id` = " .. guid)
	if resultId then
		row = { level = Result.getNumber(resultId, "level"), reason = Result.getString(resultId, "reason") }
		Result.free(resultId)
	end
	return row
end

return function(t)
	local started = os.time()
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botGuid, godGuid = bot:getGuid(), t.player:getGuid()
	local saved = AntiBot.settings.botcheckSeconds
	local function cleanup()
		AntiBot.settings.botcheckSeconds = saved
		db.query("DELETE FROM `lunaris_bot_checks` WHERE `player_id` = " .. botGuid .. " AND `sent_at` >= " .. (started - 5))
		db.query("DELETE FROM `lunaris_bot_flag_log` WHERE `flag_id` IN (SELECT `id` FROM `lunaris_bot_flags` WHERE `kind` = 'botcheck' AND `player_id` = " .. botGuid .. ")")
		db.query("DELETE FROM `lunaris_bot_flags` WHERE `kind` = 'botcheck' AND `player_id` = " .. botGuid)
	end
	cleanup()

	-- the commands, as the client uses them
	local gmCommand, hereCommand
	for _, object in ipairs(t.capture("data/scripts/talkactions/gm/tibiaot_botcheck.lua")) do
		if object.kind == "TalkAction" then
			gmCommand = object
			t.check(object.args[1] == "/botcheck" and object.calls[2] and object.calls[2][1] == "groupType" and object.calls[2][2] == "gamemaster", "/botcheck is a gamemaster command")
		end
	end
	for _, object in ipairs(t.capture("data/scripts/talkactions/player/here.lua")) do
		if object.kind == "TalkAction" then
			hereCommand = object
		end
	end
	local function proxy(player, messages)
		return setmetatable({ sendTextMessage = function(_, kind, text)
			messages[#messages + 1] = text
		end }, { __index = function(_, key)
			return function(_, ...)
				return player[key](player, ...)
			end
		end })
	end
	local godMessages, botMessages = {}, {}
	local god, botProxy = proxy(t.player, godMessages), proxy(bot, botMessages)

	-- refusals
	gmCommand.onSay(god, "/botcheck", "")
	t.check(godMessages[#godMessages]:find("^Usage: /botcheck <name>") ~= nil, "no name: " .. godMessages[#godMessages])
	gmCommand.onSay(god, "/botcheck", "Nobody Here Xyz")
	t.check(godMessages[#godMessages] == "Nobody Here Xyz is not online.", "offline: " .. godMessages[#godMessages])
	gmCommand.onSay(god, "/botcheck", "GOD")
	t.check(godMessages[#godMessages] == "Team members are not checked.", "staff: " .. godMessages[#godMessages])
	hereCommand.onSay(botProxy, "!here", "")
	t.check(botMessages[#botMessages] == "There is no team check for you right now.", "!here without a check: " .. botMessages[#botMessages])

	-- 1) answered
	AntiBot.settings.botcheckSeconds = 4
	gmCommand.onSay(god, "/botcheck", "bot tester 1")
	t.check(godMessages[#godMessages] == "Check sent to Bot Tester 1. The answer comes here within 4 s.", "sent: " .. godMessages[#godMessages])
	local check = AntiBot.checkPending(botGuid)
	t.check(check ~= nil and checkRow(check.id).outcome == "waiting" and checkRow(check.id).gm == godGuid, "the check is running and recorded with the GM")
	gmCommand.onSay(god, "/botcheck", "Bot Tester 1")
	t.check(godMessages[#godMessages] == "A check of Bot Tester 1 is already running.", "a second check: " .. godMessages[#godMessages])
	local firstId = check.id
	hereCommand.onSay(botProxy, "!here", "")
	local row = checkRow(firstId)
	t.check(botMessages[#botMessages] == "Thank you! Enjoy your game." and row.outcome == "answered" and row.answered >= started and AntiBot.checkPending(botGuid) == nil, "!here answers it: " .. botMessages[#botMessages])

	-- 2) not answered while gaining experience: review
	t.after(6000, function(t)
		t.check(checkRow(firstId).outcome == "answered", "the answered check's timer changes nothing")
		local b = Player("Bot Tester 1")
		AntiBot.startCheck(Player(t.player:getId()), "Bot Tester 1")
		local second = AntiBot.checkPending(botGuid)
		b:addExperience(50, false)
		t.after(5500, function(t)
			local r = checkRow(second.id)
			t.check(r.outcome == "hunting" and r.exp >= 50, "no answer and +" .. r.exp .. " exp meanwhile: " .. r.outcome)
			local flag = flagOf(botGuid)
			t.check(flag and flag.level == 2 and flag.reason:find("^Kept hunting without answering a team check %(4 s, %+%d+ exp%)$") ~= nil, "flagged for review: " .. (flag and flag.reason or "none"))

			-- 3) not answered while idle: recorded, no new flag
			db.query("DELETE FROM `lunaris_bot_flags` WHERE `kind` = 'botcheck' AND `player_id` = " .. botGuid)
			AntiBot.startCheck(Player(t.player:getId()), "Bot Tester 1")
			local third = AntiBot.checkPending(botGuid)
			t.after(5500, function(t)
				t.check(checkRow(third.id).outcome == "no answer" and checkRow(third.id).exp == 0, "no answer, not hunting: recorded as " .. checkRow(third.id).outcome)
				t.check(flagOf(botGuid) == nil, "and not flagged")
				cleanup()
				t.done()
			end)
		end)
	end)
end
