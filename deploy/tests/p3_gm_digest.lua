-- Phase 3 #9/#8a: the GM login line (data/scripts/creaturescripts/player/tibiaot_gm_digest.lua): how many anti-bot
-- flags (review / watch) and economy alerts are open. Seeds one of each kind, logs the script's login handler in the
-- god (told) and a bot (not told). Cleans up. Needs 1 bot.
return function(t)
	local now = os.time()
	local function cleanup()
		db.query("DELETE FROM `lunaris_bot_flags` WHERE `player_id` IN (2000000401, 2000000402)")
		db.query("DELETE FROM `lunaris_economy_alerts` WHERE `kind` = 'test' AND `day` = '2031-09-01'")
	end
	cleanup()
	local digest
	for _, object in ipairs(t.capture("data/scripts/creaturescripts/player/tibiaot_gm_digest.lua")) do
		if object.kind == "CreatureEvent" then
			digest = object
		end
	end
	local function openCounts()
		local review, watch, alerts = 0, 0, 0
		local resultId = db.storeQuery("SELECT COALESCE(SUM(`level` >= 2), 0) AS `r`, COALESCE(SUM(`level` < 2), 0) AS `w`, (SELECT COUNT(*) FROM `lunaris_economy_alerts` WHERE `status` = 'open') AS `a` FROM `lunaris_bot_flags` WHERE `status` = 'open'")
		if resultId then
			review, watch, alerts = Result.getNumber(resultId, "r"), Result.getNumber(resultId, "w"), Result.getNumber(resultId, "a")
			Result.free(resultId)
		end
		return review, watch, alerts
	end
	db.query(string.format("INSERT INTO `lunaris_bot_flags` (`kind`, `player_id`, `level`, `status`, `reason`, `first_at`, `last_at`) VALUES ('hunting', 2000000401, 2, 'open', 'test', %d, %d), ('hunting', 2000000402, 1, 'open', 'test', %d, %d)", now, now, now, now))
	db.query(string.format("INSERT INTO `lunaris_economy_alerts` (`day`, `kind`, `subject_id`, `text`, `created_at`) VALUES ('2031-09-01', 'test', 1, 'test', %d)", now))
	local review, watch, alerts = openCounts()
	local text = TibiaOTGmDigest()
	t.check(text == string.format("[GM] On the website: %d anti-bot flag%s to review, %d to watch, %d economy alert%s to check.", review, review == 1 and "" or "s", watch, alerts, alerts == 1 and "" or "s") and review >= 1 and watch >= 1 and alerts >= 1, "the line: " .. tostring(text))

	local function login(player)
		local messages = {}
		local proxy = setmetatable({ sendTextMessage = function(_, kind, message)
			messages[#messages + 1] = message
		end }, { __index = function(_, key)
			return function(_, ...)
				return player[key](player, ...)
			end
		end })
		local allowed = digest.onLogin(proxy)
		return allowed, messages
	end
	local allowed, messages = login(t.player)
	t.check(allowed == true and #messages == 1 and messages[1] == text, "a GM logging in is told")
	local bot = Player("Bot Tester 1")
	if t.check(bot ~= nil, "Bot Tester 1 is online") then
		allowed, messages = login(bot)
		t.check(allowed == true and #messages == 0, "a player logging in is not told")
	end
	cleanup()
	if select(1, openCounts()) + select(2, openCounts()) + select(3, openCounts()) == 0 then
		t.check(TibiaOTGmDigest() == nil, "nothing open: no line")
	end
	t.done()
end
