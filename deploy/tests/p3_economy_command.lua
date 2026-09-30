-- Phase 3 #8a: /economy (gamemasters; data/scripts/talkactions/gm/tibiaot_economy.lua) takes today's snapshot again:
-- the game is saved, 10 seconds later the snapshot runs and the GM gets the numbers. Checks the answer, that today's
-- rows are fresh and add up (characters' gold + guild banks = the world, as Admin > Economy shows), and the
-- once-a-minute limit. Replaces today's snapshot with a fresh one (what the command is for).
local function scalar(query, column)
	local value
	local resultId = db.storeQuery(query)
	if resultId then
		value = Result.getNumber(resultId, column)
		Result.free(resultId)
	end
	return value
end

return function(t)
	local started = os.time()
	local command
	for _, object in ipairs(t.capture("data/scripts/talkactions/gm/tibiaot_economy.lua")) do
		if object.kind == "TalkAction" then
			command = object
			t.check(object.args[1] == "/economy" and object.calls[2] and object.calls[2][2] == "gamemaster", "/economy is a gamemaster command")
		end
	end
	local messages = {}
	local god = t.player
	local proxy = setmetatable({ sendTextMessage = function(_, kind, text)
		messages[#messages + 1] = text
	end }, { __index = function(_, key)
		return function(_, ...)
			return god[key](god, ...)
		end
	end })
	command.onSay(proxy, "/economy", "")
	t.check(messages[1] == "[Economy] The game is saved; the snapshot starts in 10 seconds and the answer comes here.", "first answer: " .. tostring(messages[1]))
	command.onSay(proxy, "/economy", "")
	t.check(messages[2] and messages[2]:find("^A snapshot was started %d+ seconds ago%. Try again in a minute%.$") ~= nil, "again right away: refused (" .. tostring(messages[2]) .. ")")

	-- the answer goes to the real god (the proxy only caught the first lines): read the day's row instead
	t.after(14000, function(t)
		local day = AntiBot.dayOf(os.time())
		local takenAt = scalar(string.format("SELECT `created_at` FROM `lunaris_economy_daily` WHERE `day` = '%s'", day), "created_at") or 0
		t.check(takenAt >= started + 9, "today's snapshot was taken again 10 s after the save (" .. os.date("%H:%M:%S", takenAt) .. ")")
		local total = scalar(string.format("SELECT `total` FROM `lunaris_economy_daily` WHERE `day` = '%s'", day), "total") or -1
		local guilds = scalar(string.format("SELECT `guilds` FROM `lunaris_economy_daily` WHERE `day` = '%s'", day), "guilds") or 0
		local sum = scalar(string.format("SELECT COALESCE(SUM(`gold`), 0) AS `n` FROM `lunaris_economy_holders` WHERE `day` = '%s'", day), "n") or -1
		t.check(sum + guilds == total, string.format("today adds up: characters %s + guild banks %s = the world %s", Economy.gold(sum), Economy.gold(guilds), Economy.gold(total)))
		local bank = scalar("SELECT COALESCE(SUM(`p`.`balance`), 0) AS `n` FROM `players` `p` JOIN `accounts` `a` ON `a`.`id` = `p`.`account_id` WHERE `p`.`group_id` < 4 AND `a`.`type` < 4", "n")
		local dayBank = scalar(string.format("SELECT `bank` FROM `lunaris_economy_daily` WHERE `day` = '%s'", day), "bank")
		t.check(dayBank == bank, string.format("the bank total is every player's bank balance now: %s", Economy.gold(bank or 0)))
		t.done()
	end)
end
