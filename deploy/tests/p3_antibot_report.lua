-- Phase 3 #9: !report <name>, <reason> (AntiBot.report in data/libs/systems/anti_bot.lua, talkactions/player/report.lua).
-- Bot Tester 1 (level 20) reports Bot Tester 2 standing next to it; made-up reporters (other accounts and IPs) cover
-- the limits and the review level. Checks the refusals, the stored report, the witness mark, the flag (watch from one
-- report, review from 3 players on different IPs, the staff told), the command itself and !commands. Cleans up.
-- Needs 2 bots.
local function fakeReporter(n, level, ip, accountId)
	local pos = Position(32000, 32000, 7) -- far from everyone: never a witness
	return {
		getGuid = function()
			return 2000000200 + n
		end,
		getAccountId = function()
			return accountId or (2000000200 + n)
		end,
		getLevel = function()
			return level
		end,
		getIp = function()
			return ip
		end,
		getName = function()
			return "Fake Reporter " .. n
		end,
		getPosition = function()
			return pos
		end,
	}
end

local function flagOf(guid)
	local row
	local resultId = db.storeQuery("SELECT `id`, `level`, `reason`, `details` FROM `lunaris_bot_flags` WHERE `kind` = 'reports' AND `player_id` = " .. guid)
	if resultId then
		row = { id = Result.getNumber(resultId, "id"), level = Result.getNumber(resultId, "level"), reason = Result.getString(resultId, "reason"), details = Result.getString(resultId, "details") }
		Result.free(resultId)
	end
	return row
end

return function(t)
	local started = os.time()
	local function cleanup()
		db.query("DELETE FROM `lunaris_player_reports` WHERE `created_at` >= " .. (started - 5))
		db.query("DELETE FROM `lunaris_bot_flag_log` WHERE `flag_id` IN (SELECT `id` FROM `lunaris_bot_flags` WHERE `kind` = 'reports' AND `first_at` >= " .. (started - 5) .. ")")
		db.query("DELETE FROM `lunaris_bot_flags` WHERE `kind` = 'reports' AND `first_at` >= " .. (started - 5))
	end
	cleanup()
	local reporter, target = Player("Bot Tester 1"), Player("Bot Tester 2")
	if not t.check(reporter ~= nil and target ~= nil, "Bot Tester 1 and 2 are online") then
		return t.done()
	end
	local here = reporter:getPosition()
	target:teleportTo(Position(here.x + 1, here.y, here.z))
	local now = started

	-- refusals
	local ok, answer = AntiBot.report(fakeReporter(1, 25, 11), "", now)
	t.check(not ok and answer == AntiBot.REPORT_USAGE, "no name: the usage line")
	ok, answer = AntiBot.report(fakeReporter(2, 19, 12), "Bot Tester 2, bot", now)
	t.check(not ok and answer == "You can report players from level 20 on.", "level 19: " .. answer)
	ok, answer = AntiBot.report(fakeReporter(3, 25, 13), "Nobody Here Xyz, bot", now)
	t.check(not ok and answer == "There is no character named Nobody Here Xyz.", "unknown name: " .. answer)
	ok, answer = AntiBot.report(fakeReporter(4, 25, 14, target:getAccountId()), "Bot Tester 2, bot", now)
	t.check(not ok and answer == "You cannot report your own characters.", "own account: " .. answer)
	ok, answer = AntiBot.report(fakeReporter(5, 25, 15), "GOD, bad", now)
	t.check(not ok and answer == "Team members cannot be reported here.", "staff: " .. answer)

	-- the first report: stored, witness, a watch flag
	ok, answer = AntiBot.report(reporter, "bot tester 2 ,  hunts all night and never answers", now)
	t.check(ok and answer == "Thank you. Your report on Bot Tester 2 was sent to the " .. SERVER_NAME .. " team. Only the team sees it.", "Bot Tester 1 reports Bot Tester 2 (any letter case): " .. answer)
	local resultId = db.storeQuery("SELECT `reporter_id`, `target_id`, `reason`, `witness`, `target_online`, `place` FROM `lunaris_player_reports` WHERE `created_at` >= " .. (started - 5) .. " ORDER BY `id` DESC LIMIT 1")
	local row = {}
	if resultId then
		row = { reporter = Result.getNumber(resultId, "reporter_id"), target = Result.getNumber(resultId, "target_id"), reason = Result.getString(resultId, "reason"), witness = Result.getNumber(resultId, "witness"), online = Result.getNumber(resultId, "target_online"), place = Result.getString(resultId, "place") }
		Result.free(resultId)
	end
	t.check(row.reporter == reporter:getGuid() and row.target == target:getGuid() and row.reason == "hunts all night and never answers" and row.online == 1, "stored: who, whom, the reason, online")
	t.check(row.witness == 1 and (row.place or ""):find("reported at", 1, true) ~= nil, "standing next to it: marked as a witness (" .. tostring(row.place) .. ")")
	local flag = flagOf(target:getGuid())
	t.check(flag and flag.level == 1 and flag.reason == "Reported by 1 player in 7 days (1 saw it)", "a watch flag: " .. (flag and flag.reason or "none"))
	t.check(flag and flag.details:find("Latest: Bot Tester 1 (saw it): hunts all night and never answers", 1, true) ~= nil, "the flag shows the latest reasons: " .. (flag and flag.details or ""))

	-- limits: the same character once a day, 5 reports a day per account, a short wait between reports
	ok, answer = AntiBot.report(reporter, "Bot Tester 2, again", now + 10)
	t.check(not ok and answer == "You already reported Bot Tester 2 today. Thank you!", "the same character again: " .. answer)
	ok, answer = AntiBot.report(reporter, "Bot Tester 3, x", now + 10)
	ok, answer = AntiBot.report(reporter, "Bot Tester 4, x", now + 11)
	t.check(not ok and answer == "Please wait a moment before the next report.", "two reports within 2 seconds: " .. answer)
	local busy = fakeReporter(6, 30, 16)
	local sent = 0
	for i = 3, 7 do
		if AntiBot.report(busy, "Bot Tester " .. i .. ", test", now + i * 5) then
			sent = sent + 1
		end
	end
	ok, answer = AntiBot.report(busy, "Bot Tester 8, test", now + 60)
	t.check(sent == 5 and not ok and answer == "You can send 5 reports a day. Please try again tomorrow.", "5 reports a day per account: " .. answer)

	-- review from 3 players on different IPs (a second report from the same IP does not count twice)
	AntiBot.report(fakeReporter(7, 40, reporter:getIp()), "Bot Tester 2, same house", now + 100)
	flag = flagOf(target:getGuid())
	t.check(flag and flag.level == 1 and flag.reason:find("Reported by 1 player", 1, true) == 1, "another account on the same IP: still 1 player")
	AntiBot.report(fakeReporter(8, 40, 21), "Bot Tester 2, bot", now + 101)
	AntiBot.last = nil
	AntiBot.report(fakeReporter(9, 40, 22), "Bot Tester 2, cavebot", now + 102)
	flag = flagOf(target:getGuid())
	t.check(flag and flag.level == 2 and flag.reason == "Reported by 3 players in 7 days (1 saw it)", "3 players on different IPs: review: " .. (flag and flag.reason or "none"))
	t.check(AntiBot.last and AntiBot.last.told >= 1, "review tells the staff online")

	-- the command: answered privately, not said in the chat
	local command
	for _, object in ipairs(t.capture("data/scripts/talkactions/player/report.lua")) do
		if object.kind == "TalkAction" then
			command = object
		end
	end
	local messages = {}
	local proxy = setmetatable({ sendTextMessage = function(_, kind, text)
		messages[#messages + 1] = { kind, text }
	end }, { __index = function(_, key)
		return function(_, ...)
			return reporter[key](reporter, ...)
		end
	end })
	local handled = command.onSay(proxy, "!report", "")
	t.check(handled == true and messages[1] and messages[1][1] == MESSAGE_FAILURE and messages[1][2] == AntiBot.REPORT_USAGE, "!report alone: the usage, and the words are not said in the chat")

	local listing = TibiaOTCommandsText(reporter)
	t.check(listing:find("\nFair Play\n\n!report <name>, <reason>\n  Report a bot or rule breaker.\n  Only the team sees it.\n", 1, true) ~= nil, "!commands lists !report under Fair Play")
	cleanup()
	t.done()
end
