-- The daily reward's day and the server save (the reward wall chat, 2026-10-07; found by the adversarial review of the
-- claim): the day started at the later of the scheduled save time (06:00) and the time the save stored (global storage
-- 14110), but the save stores its own time five minutes later (its warnings come first) and "/closeserver save" any
-- time. A claim made before the save stored its time no longer matched its mark afterwards: a second claim the same
-- day. Checks, through the real handler beside a shrine: a claim before today's save stored its time still counts after
-- it, and after a manual save later; a second claim is refused both times; the wall's times are the next scheduled save.
-- Daylight saving time (the review of this fix): the day's start and the next save are at the save time by the clock
-- every day, also on the nights the clocks change (the day before took the night's offset: an hour late after the
-- clocks went back, and the day before's claims could be made again); on those nights a claim still counts until the
-- next save, the login after it costs no joker, and a claim from before the day's save does not count for it. The
-- clock changes are found in the server's own time zone (the next 400 days), and the module's clock (os.time) is set
-- to those nights for a moment. The lib and the module are loaded from disk (dofile), so old copies can be tested
-- without a restart. Bot Tester 3 on server 2; its state, inbox, place, history and 14110 are put back.
-- Run: run.ps1 -Server 2 -Bots 3 -Seconds 30 rw_cycle
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rw_crash_lib.lua")

return function(t)
	local p = Player("Bot Tester 3")
	if not t.check(p ~= nil, "Bot Tester 3 is online") then
		return t.done()
	end
	dofile("data/libs/systems/daily_reward.lua")
	dofile("data/modules/scripts/daily_reward/daily_reward.lua")
	local realExpire = DailyReward.expireAtLogin
	local S = DailyReward.storages
	local key = S.lastServerSave
	local storedBefore = RetrieveGlobalStorage(key)
	local scheduled = GetScheduledLastServerSave()
	local saved = {
		avoidDouble = p:getStorageValue(S.avoidDouble),
		day = p:getStorageValue(S.currentDayStreak),
		next = p:getStorageValue(S.nextRewardTime),
		jokers = p:getStorageValue(S.jokerTokens),
		jokerMonth = p:getStorageValue(S.avoidDoubleJoker),
		notify = p:getStorageValue(S.notifyReset),
		streak = p:kv():scoped("daily-reward"):get("streak") or false,
		prey = p:getPreyCards(),
		pos = p:getPosition(),
	}
	local historyId = 0
	local rid = db.storeQuery("SELECT MAX(`id`) AS `id` FROM `daily_reward_history`")
	if rid then
		historyId = Result.getNumber(rid, "id")
		Result.free(rid)
	end
	-- (the test's items: those its claims delivered from now on, RwCrash.inboxSince; never told apart by their userdata)
	local since = systemTime()
	local function health()
		local n = 0
		for _, item in ipairs(RwCrash.inboxSince(p, since)) do
			if item:getId() == 266 then
				n = n + item:getCount()
			end
		end
		return n
	end
	-- (the lane at its first day before every claim: a pick of 5 health potions, also when old code lets a second claim
	-- through; the days after it give prey wildcards, which a script can't take back)
	local function claim()
		p:setStorageValue(S.currentDayStreak, 0)
		local values = { 0, 1, 266, 5 }
		local i = 0
		local function nextValue()
			i = i + 1
			return values[i]
		end
		return p:selectDailyReward({ getByte = nextValue, getU16 = nextValue })
	end
	local function streak()
		return p:kv():scoped("daily-reward"):get("streak") or 0
	end

	local realTime = os.time
	local spot = RwCrash.besideShrine(p)
	-- (the login's expiry of the rewards that last 7 days is rw_expiry's; held here, as this test's clock runs a year ahead)
	DailyReward.expireAtLogin = function()
		return 0
	end
	local ok, err = pcall(function()
		if not t.check(spot ~= nil, "a free square beside a reward shrine") then
			return
		end
		p:teleportTo(spot)
		-- before today's save stored its time (its five minutes of warnings): the stored time is yesterday's
		UpdateDailyRewardGlobalStorage(key, scheduled - 86400 + 300)
		p:setStorageValue(S.avoidDouble, scheduled - 86400)
		p:setStorageValue(S.currentDayStreak, 0)
		p:setStorageValue(S.nextRewardTime, scheduled + DailyReward.serverTimeThreshold)
		claim()
		t.check(health() == 5 and DailyReward.isRewardTaken(p:getId()), "a claim before today's save stored its time (" .. health() .. " health potions)")
		-- the save at 06:05 stores its own time
		UpdateDailyRewardGlobalStorage(key, scheduled + 300)
		t.check(DailyReward.isRewardTaken(p:getId()), "after the save stored its time (five minutes after the scheduled one) the claim still counts")
		claim()
		t.check(health() == 5, "a second claim after the save is refused (" .. health() .. " health potions)")
		-- "/closeserver save" later in the day
		UpdateDailyRewardGlobalStorage(key, os.time())
		t.check(DailyReward.isRewardTaken(p:getId()), "after a manual save later in the day the claim still counts")
		claim()
		t.check(health() == 5, "a second claim after a manual save is refused (" .. health() .. " health potions)")
		if not t.check(GetScheduledNextServerSave ~= nil, "the next scheduled save is known") then
			return
		end
		local left = GetScheduledNextServerSave() - os.time()
		t.check(left > 0 and left <= 25 * 3600, "the next save is within a day from now (" .. left .. " s)")

		-- daylight saving time: the save time by the clock, worked out here apart from the lib
		local h, m, s = configManager.getString(configKeys.GLOBAL_SERVER_SAVE_TIME):match("^(%d+):(%d+):?(%d*)$")
		h, m, s = tonumber(h) or 6, tonumber(m) or 0, tonumber(s) or 0
		local function saveOn(time) -- the save on the day of `time`
			local d = os.date("*t", time)
			return os.time({ year = d.year, month = d.month, day = d.day, hour = h, min = m, sec = s })
		end
		local function atSaveTime(time)
			local d = os.date("*t", time)
			return d.hour == h and d.min == m and d.sec == s
		end
		local function dayAfter(time)
			local d = os.date("*t", time)
			return os.date("%Y-%m-%d", os.time({ year = d.year, month = d.month, day = d.day + 1, hour = 12 }))
		end
		local function show(time)
			return os.date("%Y-%m-%d %H:%M", time) .. (os.date("*t", time).isdst and " (summer time)" or "")
		end
		-- the clock changes of the next 400 days (none where the clocks never change)
		local changes = {}
		local hourStart = os.time() - os.time() % 3600
		local was = os.date("*t", hourStart).isdst
		for i = 1, 400 * 24 do
			local time = hourStart + i * 3600
			local is = os.date("*t", time).isdst
			if is ~= was then
				changes[#changes + 1] = { time = time, back = was }
				was = is
			end
		end
		-- every 15 minutes, two days each way: around now, the clock changes, a year's end and February's end
		local year = os.date("*t").year
		local centers = { os.time(), os.time({ year = year + 1, month = 1, day = 1, hour = 0 }), os.time({ year = year + 1, month = 3, day = 1, hour = 0 }) }
		for _, change in ipairs(changes) do
			centers[#centers + 1] = change.time
		end
		local bad, tried, firstBad = 0, 0, nil
		for _, center in ipairs(centers) do
			for step = -192, 192 do
				local time = center + step * 900
				local last, nextSave = GetScheduledLastServerSave(time), GetScheduledNextServerSave(time)
				tried = tried + 1
				if not (atSaveTime(last) and atSaveTime(nextSave) and last <= time and time < nextSave and os.date("%Y-%m-%d", nextSave) == dayAfter(last)) then
					bad = bad + 1
					firstBad = firstBad or string.format("at %s: the day began %s, the next save %s", show(time), show(last), show(nextSave))
				end
			end
		end
		t.check(bad == 0, string.format("the day's start and the next save are at the save time by the clock: %d of %d times wrong, around %d clock changes%s", bad, tried, #changes, firstBad and ("; first " .. firstBad) or ""))

		-- the claim and the login on those nights, through the module: its clock (os.time) set for a moment
		local function at(time, fn, ...)
			os.time = function(date)
				if date == nil then
					return time
				end
				return realTime(date)
			end
			local okAt, res = pcall(fn, ...)
			os.time = realTime
			if not okAt then
				error(res, 0)
			end
			return res
		end
		local pid = p:getId()
		-- the reward of the day before not claimed yet; three jokers (no monthly one to add)
		local function open(dayBefore, streakNow)
			p:setStorageValue(S.avoidDouble, saveOn(dayBefore) - 86400)
			p:setStorageValue(S.currentDayStreak, 0)
			p:setStorageValue(S.nextRewardTime, saveOn(dayBefore) + 3600)
			p:setStorageValue(S.jokerTokens, 3)
			p:setStorageValue(S.notifyReset, -1)
			p:kv():scoped("daily-reward"):set("streak", streakNow)
		end
		local backs, forwards = 0, 0
		for _, change in ipairs(changes) do
			local c = change.time
			local dayBefore = c - 86400
			if change.back then
				backs = backs + 1
				-- claimed the day before, four hours after its save
				open(dayBefore, 4)
				local got = health()
				at(saveOn(dayBefore) + 4 * 3600, claim)
				t.check(health() == got + 5 and streak() == 5, "the clocks go back " .. show(c) .. ": a claim the day before (" .. (health() - got) .. " health potions, streak " .. streak() .. ")")
				-- two hours after the clocks went back, before that day's save: still the same day
				t.check(at(c + 2 * 3600, DailyReward.isRewardTaken, pid), "two hours after the clocks went back (" .. show(c + 2 * 3600) .. ") the day before's claim still counts")
				got = health()
				at(c + 2 * 3600, claim)
				t.check(health() == got, "and a second claim then is refused (" .. (health() - got) .. " health potions)")
				-- that day's save stored its time; the login an hour after the save
				UpdateDailyRewardGlobalStorage(key, saveOn(c) + 300)
				at(saveOn(c) + 3600, DailyReward.init, pid)
				t.check(p:getJokerTokens() == 3 and streak() == 5, "the login after that day's save keeps the jokers (" .. p:getJokerTokens() .. ") and the streak (" .. streak() .. ")")
				t.check(not at(saveOn(c) + 3600, DailyReward.isRewardTaken, pid), "after that day's save a new reward is open")
				got = health()
				at(saveOn(c) + 3600, claim)
				t.check(health() == got + 5 and streak() == 6 and p:getJokerTokens() == 3, "the claim then (" .. (health() - got) .. " health potions, streak " .. streak() .. ", jokers " .. p:getJokerTokens() .. ")")
			else
				forwards = forwards + 1
				-- claimed the day before half an hour before its save (for the day before that)
				open(dayBefore, 4)
				p:setStorageValue(S.avoidDouble, saveOn(dayBefore) - 1800)
				p:setStorageValue(S.nextRewardTime, saveOn(dayBefore) + 3600)
				local when = c + 5400
				t.check(not at(when, DailyReward.isRewardTaken, pid), "the clocks go forward " .. show(c) .. ": at " .. show(when) .. " a claim from before the day before's save does not count for its day")
				local got = health()
				at(when, claim)
				t.check(health() == got + 5 and at(when, DailyReward.isRewardTaken, pid), "and the claim then goes through (" .. (health() - got) .. " health potions)")
			end
		end
		t.check(#changes == 0 or (backs > 0 and forwards > 0), string.format("the clock changes found: %d back, %d forward (none in a time zone without them)", backs, forwards))
	end)
	os.time = realTime
	DailyReward.expireAtLogin = realExpire
	if not ok then
		t.check(false, "error: " .. tostring(err))
	end
	-- put back: 14110, the bot's state and inbox, its history rows, its place (a moment for the teleport limit)
	UpdateDailyRewardGlobalStorage(key, storedBefore)
	for _, item in ipairs(RwCrash.inboxSince(p, since)) do
		item:remove()
	end
	db.query("DELETE FROM `daily_reward_history` WHERE `id` > " .. historyId .. " AND `player_id` = " .. p:getGuid())
	p:setStorageValue(S.avoidDouble, saved.avoidDouble)
	p:setStorageValue(S.currentDayStreak, saved.day)
	p:setStorageValue(S.nextRewardTime, saved.next)
	p:setStorageValue(S.jokerTokens, saved.jokers)
	p:setStorageValue(S.avoidDoubleJoker, saved.jokerMonth)
	p:setStorageValue(S.notifyReset, saved.notify)
	if saved.streak == false then
		p:kv():scoped("daily-reward"):remove("streak")
	else
		p:kv():scoped("daily-reward"):set("streak", saved.streak)
	end
	RwCrash.syncCollected(p)
	t.check(RetrieveGlobalStorage(key) == storedBefore, "the stored server save time is put back")
	t.check(p:getPreyCards() == saved.prey, "no prey wildcards added (" .. saved.prey .. " -> " .. p:getPreyCards() .. ")")
	t.after(1600, function(t)
		local p2 = Player("Bot Tester 3")
		local tile = Tile(saved.pos)
		local home = (tile and tile:hasFlag(TILESTATE_PROTECTIONZONE)) and saved.pos or (p2 and p2:getTown():getTemplePosition())
		if p2 then
			p2:teleportTo(home)
		end
		t.check(p2 and p2:getPosition() == home, "Bot Tester 3 is back in a protection zone")
		t.done()
	end)
end
