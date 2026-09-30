-- Phase 3 #9 / D23: the 2-characters rule watch (AntiBot.watchIps / tick in data/libs/systems/anti_bot.lua). Made-up
-- IPs (10.99.0.x) with made-up hunting characters, fed minute by minute: 3 hunting together for 30 minutes = a watch
-- flag about the IP (who, in one party or not), 2 = nothing, a break of 5+ minutes starts over, 5 = review, a home or
-- café a GM marked is quiet up to its count. The real tick with 3 idle bots on one IP raises nothing. Needs 3 bots.
local IP1, IP2, IP3 = 16802570, 33579786, 50357002 -- 10.99.0.1-3 (Canary keeps IPs in memory byte order)

local function flagOf(ip)
	local row
	local resultId = db.storeQuery("SELECT `level`, `reason`, `details`, `player_id` FROM `lunaris_bot_flags` WHERE `kind` = 'multiclient' AND `ip_key` = " .. ip)
	if resultId then
		row = { level = Result.getNumber(resultId, "level"), reason = Result.getString(resultId, "reason"), details = Result.getString(resultId, "details"), playerId = Result.getNumber(resultId, "player_id") }
		Result.free(resultId)
	end
	return row
end

local function group(n, party)
	local list = {}
	for i = 1, n do
		list[i] = { guid = 2000000300 + i, name = "Twin " .. i, info = "level 100 knight", party = party }
	end
	return list
end

return function(t)
	local function cleanup()
		for _, ip in ipairs({ IP1, IP2, IP3 }) do
			AntiBot.resetIpWatch(ip)
			db.query("DELETE FROM `lunaris_bot_flag_log` WHERE `flag_id` IN (SELECT `id` FROM `lunaris_bot_flags` WHERE `kind` = 'multiclient' AND `ip_key` = " .. ip .. ")")
			db.query("DELETE FROM `lunaris_bot_flags` WHERE `kind` = 'multiclient' AND `ip_key` = " .. ip)
			db.query("DELETE FROM `lunaris_shared_ips` WHERE `ip` = " .. ip)
		end
		AntiBot.readSharedIps()
	end
	cleanup()
	local cfg = AntiBot.settings
	t.check(cfg.sharedIpMin == 3 and cfg.sharedIpMinutes == 30, "3 characters hunting together for 30 minutes (D23)")
	local base = os.time({ year = 2031, month = 7, day = 1, hour = 12, min = 0, sec = 0 })
	local function feed(from, to, groups)
		for m = from, to do
			AntiBot.watchIps(groups, base + m * 60)
		end
	end

	-- 3 characters in one party for 29 then 30 minutes; 2 characters never
	feed(0, 29, { [IP1] = group(3, "p1"), [IP2] = group(2) })
	t.check(flagOf(IP1) == nil, "29 minutes: no flag yet")
	feed(30, 30, { [IP1] = group(3, "p1"), [IP2] = group(2) })
	local flag = flagOf(IP1)
	t.check(flag and flag.level == 1 and flag.playerId == 0 and flag.reason == "3 characters from one IP hunting at the same time for 30 min", "30 minutes: a watch flag about the IP: " .. (flag and flag.reason or "none"))
	t.check(flag and flag.details == "Twin 1 (level 100 knight), Twin 2 (level 100 knight), Twin 3 (level 100 knight); all in one party", "the flag names them and says they are in one party: " .. (flag and flag.details or ""))
	t.check(flagOf(IP2) == nil, "2 characters on one IP (allowed): never a flag")

	-- a fourth joins: the flag is refreshed with the new count; 5 = review
	feed(31, 31, { [IP1] = group(4) })
	flag = flagOf(IP1)
	t.check(flag and flag.reason:find("^4 characters") ~= nil and flag.details:find("not in one party", 1, true) ~= nil, "a fourth joins: refreshed (" .. (flag and flag.reason or "none") .. ")")
	AntiBot.last = nil
	feed(32, 32, { [IP1] = group(5) })
	flag = flagOf(IP1)
	t.check(flag and flag.level == 2 and AntiBot.last and AntiBot.last.told >= 1, "5 characters: review, the staff online told")

	-- a break of more than 5 minutes starts the 30 minutes over
	feed(33, 39, {})
	feed(40, 69, { [IP3] = group(3) })
	t.check(flagOf(IP3) == nil, "IP 3: 29 minutes after a start")
	feed(70, 76, {})
	feed(77, 106, { [IP3] = group(3) })
	t.check(flagOf(IP3) == nil, "after a 7-minute break the time starts over (29 minutes again: no flag)")

	-- a home or café marked by a GM: quiet up to its count, flagged above it with the GM's note
	db.query(string.format("INSERT INTO `lunaris_shared_ips` (`ip`, `max_chars`, `note`, `added_at`) VALUES (%d, 3, 'Family of three', %d)", IP2, os.time()))
	AntiBot.readSharedIps(base)
	feed(200, 240, { [IP2] = group(3) })
	t.check(flagOf(IP2) == nil, "a known home of 3: 3 hunting for 40 minutes, no flag")
	feed(241, 275, { [IP2] = group(4) })
	flag = flagOf(IP2)
	t.check(flag and flag.reason:find("^4 characters") ~= nil and flag.details:find("known shared IP (up to 3): Family of three", 1, true) ~= nil, "4 on it: flagged, with the GM's note: " .. (flag and flag.details or "none"))

	-- the real tick: bots on one IP that are not hunting raise nothing
	local bots = { Player("Bot Tester 1"), Player("Bot Tester 2"), Player("Bot Tester 3") }
	if t.check(bots[1] and bots[2] and bots[3] and bots[1]:getIp() == bots[3]:getIp(), "3 bots online from one IP") then
		for m = 0, 40 do
			AntiBot.tick(base + 100000 + m * 60)
		end
		t.check(flagOf(bots[1]:getIp()) == nil, "3 characters from one IP not hunting: no flag")
		for _, bot in ipairs(bots) do
			AntiBot.forget(bot:getGuid())
		end
	end
	cleanup()
	t.done()
end
