-- The daily reward's streak, missed days and jokers as real Tibia (the reward wall chat, 2026-10-07; owner D98 (2);
-- TibiaWiki "Daily Reward System", tibia.com news 5808): a missed server save cycle resets the streak to 1 at the next
-- claim, and the bonuses stay until then (it was reset at the login, and the bonuses went at once); jokers are used at
-- that claim, one for each missed cycle, and kept when there are too few (they were used at the login, and all of them
-- were wiped when there were too few); one joker per character at the first server save of each month, at most 3 (one
-- came at the first login of a month, however many months had passed), none for a character made this month, a count
-- above 3 never lowered, the old month-number mark read right on the night a month begins; a cycle in which the server
-- crashed does not count as missed, and which cycles a start forgives after a crash (the database and the KV stood in
-- for). The texts at the login (once a cycle) and at the claim. Through the real login step (DailyReward.init) and the
-- real claim (Player.selectDailyReward beside a shrine). The module is loaded from disk (dofile), so an old copy can be
-- tested without a restart. Bot Tester 3 on server 2; its state, inbox, place and history rows are put back, and the
-- crash grace's list in memory too. Run: run.ps1 -Server 2 -Bots 3 -Seconds 30 rw_jokers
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
	local saved = {
		avoidDouble = p:getStorageValue(S.avoidDouble),
		day = p:getStorageValue(S.currentDayStreak),
		next = p:getStorageValue(S.nextRewardTime),
		tokens = p:getStorageValue(S.collectionTokens),
		jokers = p:getStorageValue(S.jokerTokens),
		jokerMonth = p:getStorageValue(S.avoidDoubleJoker),
		notify = p:getStorageValue(S.notifyReset),
		streak = p:kv():scoped("daily-reward"):get("streak") or false,
		prey = p:getPreyCards(),
		pos = p:getPosition(),
	}
	-- (the crash grace's list in memory only: the test never writes its global storage keys)
	local graceListBefore = DailyReward.forgiven
	local historyId = 0
	local rid = db.storeQuery("SELECT MAX(`id`) AS `id` FROM `daily_reward_history`")
	if rid then
		historyId = Result.getNumber(rid, "id")
		Result.free(rid)
	end
	-- (the test's items: those its claims delivered from now on, RwCrash.inboxSince; never told apart by their userdata)
	local since = systemTime()
	-- messages the bot gets (the claim's and the login's), caught and passed on
	local messages = {}
	local realSend = rawget(Player, "sendTextMessage")
	local sendFn = Player.sendTextMessage

	-- (the lane at its first day before every claim: a pick of 5 health potions, also when old code lets a claim through;
	-- the days after it give prey wildcards, which a script can't take back)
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
	-- the scheduled save `days` days ago (the start of that cycle)
	local function cycleAgo(days)
		return GetScheduledLastServerSave(GetScheduledLastServerSave() - days * 86400 + 3600)
	end
	-- the last claim `days` cycles ago, the streak, the jokers
	local function state(daysAgo, streak, jokers)
		p:setStorageValue(S.avoidDouble, cycleAgo(daysAgo))
		p:setStorageValue(S.nextRewardTime, cycleAgo(daysAgo) + DailyReward.serverTimeThreshold)
		p:setStorageValue(S.notifyReset, -1)
		p:setStorageValue(S.jokerTokens, jokers)
		p:kv():scoped("daily-reward"):set("streak", streak)
		-- (this month's joker already given: only the claim's rules are tested here)
		local d = os.date("*t", GetScheduledLastServerSave())
		p:setStorageValue(S.avoidDoubleJoker, DailyReward.jokerMonthMark and DailyReward.jokerMonthMark(d) or d.month)
		for _, item in ipairs(RwCrash.inboxSince(p, since)) do
			item:remove()
		end
	end
	local function streak()
		return p:kv():scoped("daily-reward"):get("streak") or 0
	end
	local function jokers()
		return p:getJokerTokens()
	end

	local spot = RwCrash.besideShrine(p)
	-- (the login's expiry of the rewards that last 7 days is rw_expiry's; held here, as this test's clock runs a month ahead)
	DailyReward.expireAtLogin = function()
		return 0
	end
	local ok, err = pcall(function()
		rawset(Player, "sendTextMessage", function(self, type, text, ...)
			if self:getId() == p:getId() then
				messages[#messages + 1] = tostring(text)
			end
			return sendFn(self, type, text, ...)
		end)
		if not t.check(spot ~= nil, "a free square beside a reward shrine") then
			return
		end
		p:teleportTo(spot)
		-- no crash grace for this test's days
		DailyReward.forgiven = {}

		-- 1. claimed yesterday: the streak goes on, no joker used
		state(1, 4, 2)
		DailyReward.init(p:getId())
		claim()
		t.check(streak() == 5 and jokers() == 2, "claimed yesterday: the streak goes on (" .. streak() .. ") and no joker is used (" .. jokers() .. ")")

		-- 2. two cycles missed, two jokers: the login keeps the streak and the jokers, and says so once a cycle; the claim
		-- uses both and says so
		local function said()
			return table.concat(messages, " | ")
		end
		state(3, 4, 2)
		messages = {}
		DailyReward.init(p:getId())
		t.check(streak() == 4 and jokers() == 2, "two cycles missed: the login keeps the streak (" .. streak() .. ", the bonuses with it) and the jokers (" .. jokers() .. ")")
		t.check(said():find("You did not claim your daily reward in time. When you claim the next one, 2 Daily Reward Jokers will keep your reward streak.", 1, true) ~= nil,
			"the login says the jokers will keep the streak (" .. said():sub(1, 200) .. ")")
		messages = {}
		DailyReward.init(p:getId())
		t.check(said():find("daily reward", 1, true) == nil and p:getStorageValue(S.notifyReset) == DailyReward.cycleStart(),
			"a second login in the same cycle says nothing more (" .. said():sub(1, 120) .. ")")
		messages = {}
		claim()
		t.check(streak() == 5 and jokers() == 0, "the claim uses both jokers and the streak goes on (" .. streak() .. ", jokers " .. jokers() .. ")")
		t.check(said():find("You used 2 Daily Reward Jokers to keep your reward streak.", 1, true) ~= nil, "the claim says so (" .. said():sub(1, 200) .. ")")

		-- 3. three cycles missed, two jokers: the login keeps the streak; the claim starts it again at 1, the jokers stay
		state(4, 6, 2)
		messages = {}
		DailyReward.init(p:getId())
		t.check(streak() == 6 and jokers() == 2, "three cycles missed, two jokers: the login keeps the streak (" .. streak() .. ") and the jokers (" .. jokers() .. ")")
		t.check(said():find("You did not claim your daily reward in time. Your reward streak starts again when you claim the next one.", 1, true) ~= nil,
			"the login says the streak starts again at the next claim (" .. said():sub(1, 200) .. ")")
		messages = {}
		claim()
		t.check(streak() == 1 and jokers() == 2, "the claim starts the streak again at 1 (" .. streak() .. ") and keeps the jokers (" .. jokers() .. ")")
		t.check(said():find("You did not claim your daily reward in time, so your reward streak starts again.", 1, true) ~= nil, "the claim says so (" .. said():sub(1, 200) .. ")")

		-- 4. a cycle in which the server crashed is not counted as missed
		if t.check(DailyReward.cycleIndex ~= nil, "the cycles are counted") then
			state(3, 4, 1)
			DailyReward.forgiven = { DailyReward.cycleIndex(cycleAgo(2)) }
			claim()
			t.check(streak() == 5 and jokers() == 0, "two cycles missed, one of them a crash's: one joker used, the streak goes on (" .. streak() .. ", jokers " .. jokers() .. ")")
			DailyReward.forgiven = {}
		end

		-- 5. the monthly jokers: one per first server save of a month since the last, at most 3; none for a new character
		if t.check(DailyReward.grantJokers ~= nil and DailyReward.jokerMonthMark ~= nil, "the monthly jokers are counted") then
			local d = os.date("*t", GetScheduledLastServerSave())
			local function monthsAgo(n)
				local m = { year = d.year, month = d.month - n, day = 1, hour = 12 }
				return os.date("*t", os.time(m))
			end
			p:setStorageValue(S.jokerTokens, 1)
			p:setStorageValue(S.avoidDoubleJoker, DailyReward.jokerMonthMark(monthsAgo(1)))
			DailyReward.init(p:getId())
			t.check(jokers() == 2, "the last joker came last month: one more (" .. jokers() .. ")")
			DailyReward.init(p:getId())
			t.check(jokers() == 2, "a second login the same month: none more (" .. jokers() .. ")")
			p:setStorageValue(S.jokerTokens, 0)
			p:setStorageValue(S.avoidDoubleJoker, DailyReward.jokerMonthMark(monthsAgo(4)))
			DailyReward.init(p:getId())
			t.check(jokers() == 3, "four months since the last: three, at most (" .. jokers() .. ")")
			p:setStorageValue(S.jokerTokens, 0)
			p:setStorageValue(S.avoidDoubleJoker, -1)
			DailyReward.init(p:getId())
			t.check(jokers() == 0 and p:getStorageValue(S.avoidDoubleJoker) == DailyReward.jokerMonthMark(d),
				"a new character: no joker this month, the first at the next month's first save (" .. jokers() .. ")")
			p:setStorageValue(S.jokerTokens, 0)
			p:setStorageValue(S.avoidDoubleJoker, monthsAgo(1).month)
			DailyReward.init(p:getId())
			t.check(jokers() == 1, "the old mark (a month's number) from last month: one more (" .. jokers() .. ")")
			-- (a login in the month the old code marked changes nothing: no snapshot of a bot sees this change)
			p:setStorageValue(S.avoidDoubleJoker, d.month)
			DailyReward.init(p:getId())
			t.check(jokers() == 1 and p:getStorageValue(S.avoidDoubleJoker) == d.month,
				"the old mark of this month: no joker, and the mark stays as the old code left it (" .. p:getStorageValue(S.avoidDoubleJoker) .. ")")
			-- a count above 3 (none so far) is never lowered
			p:setStorageValue(S.jokerTokens, 5)
			p:setStorageValue(S.avoidDoubleJoker, DailyReward.jokerMonthMark(monthsAgo(1)))
			DailyReward.init(p:getId())
			t.check(jokers() == 5, "five jokers and a month due: still five (" .. jokers() .. ")")
			-- the old code marked the calendar's month: between midnight and the first save of a month its mark is the new
			-- month while the cycle is still the old one's; that month counts as given (the module's clock set for a moment)
			local realTime = os.time
			local nextMonth = os.time({ year = d.year, month = d.month + 1, day = 1, hour = 0, min = 30 })
			local calendar = os.date("*t", nextMonth).month
			local function at(time)
				os.time = function(date)
					if date == nil then
						return time
					end
					return realTime(date)
				end
				local okAt, e = pcall(DailyReward.init, p:getId())
				os.time = realTime
				if not okAt then
					error(e, 0)
				end
			end
			p:setStorageValue(S.jokerTokens, 1)
			p:setStorageValue(S.avoidDoubleJoker, calendar)
			at(nextMonth)
			t.check(jokers() == 1 and p:getStorageValue(S.avoidDoubleJoker) == calendar, "00:30 on the 1st, the old code's mark of the new month: no joker yet (" .. jokers() .. ")")
			at(nextMonth + 7 * 3600)
			t.check(jokers() == 1, "07:30, after that month's first save: none more, the old code gave it (" .. jokers() .. ")")
		end

		-- 6. the crash grace's rules (the database and the KV stood in for): which cycles a start forgives
		if t.check(DailyReward.onServerStart ~= nil and DailyReward.runIdKey ~= nil, "the crash grace notes the running cycle and run") then
			local store, kvStore = {}, {}
			local real = { retrieve = RetrieveGlobalStorage, update = UpdateDailyRewardGlobalStorage, kv = kv, forgiven = DailyReward.forgiven, running = DailyReward.runningCycle }
			local now = DailyReward.cycleIndex(os.time())
			local function start(lastCycle, cleanStop)
				store = { [DailyReward.runningKey] = lastCycle, [DailyReward.runIdKey] = 1234 }
				kvStore = { ["clean-stop"] = cleanStop }
				RetrieveGlobalStorage = function(key)
					return store[key] or 1
				end
				UpdateDailyRewardGlobalStorage = function(key, value)
					store[key] = value
				end
				kv = {
					scoped = function()
						return {
							get = function(_, key)
								return kvStore[key]
							end,
							set = function(_, key, value)
								kvStore[key] = value
							end,
						}
					end,
				}
				local okStart, e = pcall(DailyReward.onServerStart)
				RetrieveGlobalStorage, UpdateDailyRewardGlobalStorage, kv = real.retrieve, real.update, real.kv
				if not okStart then
					error(e, 0)
				end
				local keys = {}
				for _, key in ipairs(DailyReward.graceKeys) do
					local v = store[key]
					if v and v > 1 then
						keys[#keys + 1] = v - now
					end
				end
				return table.concat(keys, ",")
			end
			local ok6, e6 = pcall(function()
				t.check(start(now - 1, nil) == "0,-1" and store[DailyReward.runningKey] == now and store[DailyReward.runIdKey] ~= 1234,
					"a crash in yesterday's cycle, the start today: both cycles forgiven (" .. start(now - 1, nil) .. "), this run noted")
				t.check(start(now - 1, 1234) == "", "a clean stop yesterday: nothing forgiven")
				t.check(start(now - 5, 999) == "0,-1,-2", "an outage of five cycles: the last three forgiven (" .. start(now - 5, 999) .. ")")
				t.check(start(2, nil) == "", "the first version's flag (2) is no cycle: nothing forgiven")
				t.check(start(1, nil) == "", "the first start (nothing noted): nothing forgiven")
				store[DailyReward.runIdKey] = 4321
				RetrieveGlobalStorage = function(key)
					return store[key] or 1
				end
				local kvSet
				kv = {
					scoped = function()
						return {
							set = function(_, key, value)
								kvSet = value
							end,
						}
					end,
				}
				local okStop = pcall(DailyReward.onServerStop)
				RetrieveGlobalStorage, kv = real.retrieve, real.kv
				t.check(okStop and kvSet == 4321, "a clean stop leaves the run's id for the save to write (" .. tostring(kvSet) .. ")")
			end)
			RetrieveGlobalStorage, UpdateDailyRewardGlobalStorage, kv = real.retrieve, real.update, real.kv
			DailyReward.runningCycle = real.running
			if not ok6 then
				t.check(false, "error: " .. tostring(e6))
			end
		end
	end)
	rawset(Player, "sendTextMessage", realSend)
	DailyReward.expireAtLogin = realExpire
	if not ok then
		t.check(false, "error: " .. tostring(err))
	end
	DailyReward.forgiven = graceListBefore
	-- put back: the bot's state and inbox, its history rows, its place (a moment for the teleport limit)
	for _, item in ipairs(RwCrash.inboxSince(p, since)) do
		item:remove()
	end
	db.query("DELETE FROM `daily_reward_history` WHERE `id` > " .. historyId .. " AND `player_id` = " .. p:getGuid())
	p:setStorageValue(S.avoidDouble, saved.avoidDouble)
	p:setStorageValue(S.currentDayStreak, saved.day)
	p:setStorageValue(S.nextRewardTime, saved.next)
	p:setStorageValue(S.collectionTokens, saved.tokens)
	p:setStorageValue(S.jokerTokens, saved.jokers)
	p:setStorageValue(S.avoidDoubleJoker, saved.jokerMonth)
	p:setStorageValue(S.notifyReset, saved.notify)
	if saved.streak == false then
		p:kv():scoped("daily-reward"):remove("streak")
	else
		p:kv():scoped("daily-reward"):set("streak", saved.streak)
	end
	RwCrash.syncCollected(p)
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
