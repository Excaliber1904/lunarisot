-- Phase 3 #9: the anti-bot hunting tracker and flags (data/libs/systems/anti_bot.lua). Simulates days of hunting for a
-- made-up character (no real player: the server's own minute tick keeps running meanwhile) with fake times in June
-- 2031, checks breaks, stretches, day totals, the 3-days streak, the flag levels, what a GM's review does to later
-- raises, the batched write, the start-up clean-up, the real minute tick (staff skipped) and the cost for 500 players.
-- Cleans up its rows. Needs 1 bot.
local GUID = 2000000001
local NAME = "Test Hunter"

local function at(y, m, d, h, mi)
	return os.time({ year = y, month = m, day = d, hour = h, min = mi or 0, sec = 0 })
end

local function flagRow(guid)
	local row
	local resultId = db.storeQuery("SELECT `id`, `level`, `status`, `reason`, `details`, `hits` FROM `lunaris_bot_flags` WHERE `kind` = 'hunting' AND `player_id` = " .. guid)
	if resultId then
		row = { id = Result.getNumber(resultId, "id"), level = Result.getNumber(resultId, "level"), status = Result.getString(resultId, "status"), reason = Result.getString(resultId, "reason"), details = Result.getString(resultId, "details"), hits = Result.getNumber(resultId, "hits") }
		Result.free(resultId)
	end
	return row
end

local function scalar(query, column)
	local value
	local resultId = db.storeQuery(query)
	if resultId then
		value = Result.getNumber(resultId, column)
		Result.free(resultId)
	end
	return value
end

local function cleanup()
	AntiBot.forget(GUID)
	db.query("DELETE FROM `lunaris_bot_flag_log` WHERE `flag_id` IN (SELECT `id` FROM `lunaris_bot_flags` WHERE `player_id` = " .. GUID .. ")")
	db.query("DELETE FROM `lunaris_bot_flags` WHERE `player_id` = " .. GUID)
	db.query("DELETE FROM `lunaris_activity` WHERE `player_id` = " .. GUID)
end

return function(t)
	local cfg = AntiBot.settings
	t.check(cfg.breakMinutes == 20 and cfg.stretchWatchHours == 8 and cfg.stretchReviewHours == 12 and cfg.dayWatchHours == 14 and cfg.dayReviewHours == 18 and cfg.streakDays == 3 and cfg.streakHours == 12, "thresholds as approved: break 20 min, stretch 8/12 h, day 14/18 h, 3 days of 12 h")
	cleanup()

	-- a simulated character: exp grows by 1000 in every active minute
	local exp, active = 1000000, 0
	local base = at(2031, 6, 10, 7, 0)
	local function minute(m, isActive, baseTime)
		if isActive then
			exp = exp + 1000
			active = active + 1
		end
		AntiBot.observe({ guid = GUID, exp = exp, ip = 16777343, name = NAME, accountId = 0, info = "test character" }, (baseTime or base) + m * 60)
	end

	-- the server day
	t.check(AntiBot.dayOf(at(2031, 6, 11, 5, 59)) == "2031-06-10" and AntiBot.dayOf(at(2031, 6, 11, 6, 0)) == "2031-06-11", "a server day runs from one 06:00 server save to the next")

	-- 1) eight hours with a 15-minute refill trip every hour: one stretch, a watch flag at 8.0 h
	minute(0, false)
	local refill = function(m)
		return m % 100 >= 50 and m % 100 < 65
	end
	for m = 1, 479 do
		minute(m, not refill(m))
	end
	t.check(flagRow(GUID) == nil, "7 h 59 min of hunting with 15-minute refill trips: no flag yet")
	minute(480, true)
	local flag = flagRow(GUID)
	t.check(flag ~= nil and flag.level == 1 and flag.status == "open" and flag.reason == "8.0 h of hunting without a break", "at 8 h without a 20-minute break: a watch flag: " .. (flag and flag.reason or "none"))
	t.check(AntiBot.state(GUID).stretchStart == base, "refill trips of 15 minutes do not end the stretch")

	-- 2) 20 minutes without experience end a stretch, 19 do not
	for m = 481, 500 do
		minute(m, false)
	end
	minute(501, true)
	t.check(AntiBot.state(GUID).stretchStart == base + 500 * 60, "20 minutes in a row without experience: a new stretch starts")
	for m = 502, 510 do
		minute(m, true)
	end
	for m = 511, 529 do
		minute(m, false)
	end
	minute(530, true)
	t.check(AntiBot.state(GUID).stretchStart == base + 500 * 60, "19 minutes without experience: still the same stretch")

	-- 3) the day total reaches 18 h: review, and the staff online (this god) is told
	local reviewAt
	for m = 531, 1300 do
		minute(m, true)
		if not reviewAt and AntiBot.last and AntiBot.last.level == 2 then
			reviewAt = m
		end
	end
	flag = flagRow(GUID)
	t.check(flag and flag.level == 2 and flag.reason == "18.0 h of hunting today" and flag.hits == 2, "18 h of hunting in one server day: review (" .. (flag and (flag.reason .. ", " .. flag.hits .. " raises") or "none") .. ")")
	t.check(AntiBot.last and AntiBot.last.told >= 1, "reaching review tells the staff online: " .. (AntiBot.last and AntiBot.last.told or 0))
	t.check(flag and flag.details:find("experience per 10 minutes varied", 1, true) ~= nil and flag.details:find("today 18.0 h hunted", 1, true) ~= nil, "the flag says the pace and the day: " .. (flag and flag.details or ""))
	t.check(scalar("SELECT COUNT(*) AS `n` FROM `lunaris_bot_flag_log` WHERE `flag_id` = " .. (flag and flag.id or 0), "n") == 2, "every raise is in the flag log (2)")

	-- 4) the batched write
	local rows = AntiBot.flush(true)
	local minutes = scalar("SELECT `hunt_minutes` FROM `lunaris_activity` WHERE `player_id` = " .. GUID .. " AND `day` = '2031-06-10'", "hunt_minutes")
	local gainedExp = scalar("SELECT `experience` FROM `lunaris_activity` WHERE `player_id` = " .. GUID .. " AND `day` = '2031-06-10'", "experience")
	local longest = scalar("SELECT `longest_stretch` FROM `lunaris_activity` WHERE `player_id` = " .. GUID .. " AND `day` = '2031-06-10'", "longest_stretch")
	t.check(rows >= 1 and minutes == active and gainedExp == active * 1000, string.format("written: %d minutes hunted (expected %d), %s experience", minutes or -1, active, tostring(gainedExp)))
	t.check(longest == 800, "longest stretch of the day: " .. tostring(longest) .. " minutes (500 to 1300)")
	t.check(next(AntiBot.state(GUID).pending) == nil, "nothing left to write after the write")

	-- 5) a GM's review: what later raises do
	local subject = { playerId = GUID, accountId = 0, name = NAME, ip = 16777343 }
	local now = at(2031, 6, 12, 12, 0)
	db.query(string.format("UPDATE `lunaris_bot_flags` SET `status` = 'cleared', `reviewed_level` = 2, `reviewed_at` = %d WHERE `id` = %d", now - 86400, flag.id))
	local _, told = AntiBot.raise("hunting", subject, 2, "test: review again", "", now)
	flag = flagRow(GUID)
	t.check(flag.status == "cleared" and told == 0, "cleared at review a day ago: another review stays cleared, nobody told")
	db.query(string.format("UPDATE `lunaris_bot_flags` SET `reviewed_level` = 1 WHERE `id` = %d", flag.id))
	_, told = AntiBot.raise("hunting", subject, 2, "test: higher", "", now)
	flag = flagRow(GUID)
	t.check(flag.status == "open" and flag.level == 2 and told >= 1, "cleared at watch: a review reopens it and tells the staff")
	db.query(string.format("UPDATE `lunaris_bot_flags` SET `status` = 'cleared', `reviewed_level` = 2, `reviewed_at` = %d WHERE `id` = %d", now - 8 * 86400, flag.id))
	_, told = AntiBot.raise("hunting", subject, 1, "test: a week later", "", now)
	flag = flagRow(GUID)
	t.check(flag.status == "open" and flag.level == 1 and told == 0, "cleared 8 days ago: even a watch reopens it (at watch, nobody told)")
	db.query(string.format("UPDATE `lunaris_bot_flags` SET `status` = 'banned' WHERE `id` = %d", flag.id))
	_, told = AntiBot.raise("hunting", subject, 2, "test: banned", "", now)
	flag = flagRow(GUID)
	t.check(flag.status == "banned" and told == 0, "banned: only refreshed")
	cleanup()

	-- 6) three days in a row with 12 h: review, even with breaks and no long stretch
	db.query("INSERT INTO `lunaris_activity` (`player_id`, `day`, `hunt_minutes`) VALUES (" .. GUID .. ", '2031-06-11', 780), (" .. GUID .. ", '2031-06-12', 750)")
	local day3 = at(2031, 6, 13, 6, 30)
	exp, active = 1000000, 0
	minute(0, false, day3)
	for m = 1, 400 do
		minute(m, true, day3)
	end
	for m = 401, 430 do
		minute(m, false, day3)
	end
	for m = 431, 750 do
		minute(m, true, day3)
	end
	flag = flagRow(GUID)
	t.check(flag and flag.level == 2 and flag.reason == "12+ h of hunting 3 days in a row", "12 h on the third day in a row (breaks, stretches under 8 h): review: " .. (flag and flag.reason or "none"))
	cleanup()
	db.query("INSERT INTO `lunaris_activity` (`player_id`, `day`, `hunt_minutes`) VALUES (" .. GUID .. ", '2031-06-12', 750)")
	exp = 1000000
	minute(0, false, day3)
	for m = 1, 400 do
		minute(m, true, day3)
	end
	for m = 401, 430 do
		minute(m, false, day3)
	end
	for m = 431, 750 do
		minute(m, true, day3)
	end
	t.check(flagRow(GUID) == nil, "only 2 days in a row: no flag")
	cleanup()

	-- 7) start-up clean-up
	db.query("INSERT INTO `lunaris_activity` (`player_id`, `day`, `hunt_minutes`) VALUES (" .. GUID .. ", '2020-01-01', 5)")
	AntiBot.onStartup()
	t.check(scalar("SELECT COUNT(*) AS `n` FROM `lunaris_activity` WHERE `player_id` = " .. GUID, "n") == 0, "start-up deletes activity older than " .. cfg.keepDays .. " days")

	-- 8) the real minute tick: players are tracked, staff is not
	local bot = Player("Bot Tester 1")
	if t.check(bot ~= nil, "Bot Tester 1 is online") then
		AntiBot.tick(os.time())
		t.check(AntiBot.state(bot:getGuid()) ~= nil and AntiBot.state(t.player:getGuid()) == nil, "the tick tracks Bot Tester 1 and skips the god")
		local text = AntiBot.describe({ player = bot })
		t.check(text:find("^Level %d+ %a+") ~= nil and text:find("IP ", 1, true) ~= nil, "what GMs get: " .. text)
	end

	-- 9) cost: 500 players for an hour
	local started = os.clock()
	for i = 1, 500 do
		AntiBot.observe({ guid = 1900000000 + i, exp = 1000, ip = 1, name = "Load " .. i, accountId = 0 }, base)
	end
	local firstMinute = os.clock() - started
	started = os.clock()
	for m = 1, 60 do
		for i = 1, 500 do
			AntiBot.observe({ guid = 1900000000 + i, exp = 1000 + m * (i % 3 == 0 and 0 or 500), ip = 1 }, base + m * 60)
		end
	end
	local perMinute = (os.clock() - started) / 60
	for i = 1, 500 do
		AntiBot.forget(1900000000 + i)
	end
	t.check(perMinute < 0.02, string.format("500 players: %.2f ms per minute (first sight with the day lookup: %.1f ms)", perMinute * 1000, firstMinute * 1000))
	cleanup()
	t.done()
end
