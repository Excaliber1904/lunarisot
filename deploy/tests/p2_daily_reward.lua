-- Daily reward (owner report 2026-09-28: the client showed the reward as collected when it was not). Checks:
--   * the reward day rolls over at globalServerSaveTime even when the server was not online for the save (the stored
--     "last server save" was only written by the save itself, so yesterday's claim kept matching all day)
--   * a claim from the reward shrine: items to the store inbox, the right history text, the day marked collected,
--     the streak advanced; a second claim the same day and a claim of more items than allowed are refused
-- Uses Bot Tester 3 (a sorcerer) and puts its daily reward state back afterwards. Run: run.ps1 -Bots 3 p2_daily_reward
-- (the reward wall chat, 2026-10-07: a free claim counts only beside a reward shrine now, so the bot claims beside one
-- and goes back to a protection zone; deploy\tests\systems-suite.ps1 runs it on server 2)
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rw_crash_lib.lua")

return function(t)
	local p = Player("Bot Tester 3")
	if not t.check(p ~= nil, "Bot Tester 3 is online") then
		return t.done()
	end
	local home = p:getPosition()
	local homeTile = Tile(home)
	if not (homeTile and homeTile:hasFlag(TILESTATE_PROTECTIONZONE)) then
		home = p:getTown():getTemplePosition()
	end
	local spot = RwCrash.besideShrine(p)
	if not t.check(spot ~= nil, "a free square beside a reward shrine") then
		return t.done()
	end
	p:teleportTo(spot)

	-- the scheduled server save (06:00) by the clock
	local function at(y, mo, d, h, mi)
		return os.time({ year = y, month = mo, day = d, hour = h, min = mi, sec = 0 })
	end
	local cases = {
		{ at(2026, 9, 28, 5, 59), at(2026, 9, 27, 6, 0), "05:59 -> yesterday 06:00" },
		{ at(2026, 9, 28, 6, 0), at(2026, 9, 28, 6, 0), "06:00 -> today 06:00" },
		{ at(2026, 9, 28, 23, 0), at(2026, 9, 28, 6, 0), "23:00 -> today 06:00" },
		{ at(2026, 10, 1, 3, 0), at(2026, 9, 30, 6, 0), "1 October 03:00 -> 30 September 06:00" },
	}
	for _, c in ipairs(cases) do
		t.check(GetScheduledLastServerSave(c[1]) == c[2], "scheduled server save: " .. c[3])
	end

	local key = DailyReward.storages.lastServerSave
	local storedBefore = RetrieveGlobalStorage(key)
	local scheduled = GetScheduledLastServerSave()
	-- a server that was offline at the last save: the stored value is two days old
	UpdateDailyRewardGlobalStorage(key, scheduled - 2 * 86400 + 300)
	t.check(GetDailyRewardLastServerSave() == scheduled, "the reward day starts at the scheduled save even if the save did not run")

	local saved = {
		avoidDouble = p:getStorageValue(DailyReward.storages.avoidDouble),
		streak = p:getDayStreak(),
		level = p:getStreakLevel(),
		next = p:getNextRewardTime(),
	}
	local historyId = 0
	local rid = db.storeQuery("SELECT MAX(`id`) AS `id` FROM `daily_reward_history`")
	if rid then
		historyId = Result.getNumber(rid, "id")
		Result.free(rid)
	end

	-- claimed during the previous reward day: available again now
	p:setStorageValue(DailyReward.storages.avoidDouble, scheduled - 86400 + 300)
	t.check(not DailyReward.isRewardTaken(p:getId()), "a reward claimed yesterday does not count as collected today")

	-- (the test's items: those its claims deliver from now on, RwCrash.inboxSince; the inbox was emptied here, and at
	-- the end, whatever the bot had in it)
	local since = systemTime()
	local function claim(columns)
		local values = { 0, #columns } -- 0 = from the reward shrine (no instant reward token)
		for _, c in ipairs(columns) do
			values[#values + 1] = c[1]
			values[#values + 1] = c[2]
		end
		local i = 0
		local function nextValue()
			i = i + 1
			return values[i]
		end
		return p:selectDailyReward({ getByte = nextValue, getU16 = nextValue })
	end
	local function inboxCount(id)
		local n = 0
		for _, item in ipairs(RwCrash.inboxSince(p, since)) do
			if item:getId() == id then
				n = n + item:getCount()
			end
		end
		return n
	end

	-- too many items: refused, nothing given, reward still available
	p:setDayStreak(0)
	claim({ { 266, 8 }, { 268, 8 } })
	t.check(inboxCount(266) == 0 and inboxCount(268) == 0 and not DailyReward.isRewardTaken(p:getId()), "picking 16 items when 10 are allowed is refused")

	-- a real claim: 5 health + 5 mana potions (premium: 10 items on day 1)
	claim({ { 266, 5 }, { 268, 5 } })
	t.check(inboxCount(266) == 5 and inboxCount(268) == 5, "the reward (5 health and 5 mana potions) is in the store inbox")
	t.check(DailyReward.isRewardTaken(p:getId()), "the reward counts as collected today")
	t.check(p:getDayStreak() == 1, "the streak advanced to day 2 (" .. p:getDayStreak() .. ")")
	local text
	rid = db.storeQuery("SELECT `description` FROM `daily_reward_history` WHERE `id` > " .. historyId .. " AND `player_id` = " .. p:getGuid() .. " ORDER BY `id` DESC LIMIT 1")
	if rid then
		text = Result.getString(rid, "description")
		Result.free(rid)
	end
	t.check(text == "Claimed reward no. 1. Picked items: 5x health potion, 5x mana potion.", "history: " .. tostring(text))

	-- the same day again: refused
	claim({ { 266, 5 }, { 268, 5 } })
	t.check(inboxCount(266) == 5, "a second claim the same day is refused")

	-- put everything back
	for _, item in ipairs(RwCrash.inboxSince(p, since)) do
		item:remove()
	end
	db.query("DELETE FROM `daily_reward_history` WHERE `id` > " .. historyId .. " AND `player_id` = " .. p:getGuid())
	p:setStorageValue(DailyReward.storages.avoidDouble, saved.avoidDouble)
	p:setDayStreak(saved.streak)
	p:setStreakLevel(saved.level)
	p:setNextRewardTime(saved.next)
	RwCrash.syncCollected(p)
	UpdateDailyRewardGlobalStorage(key, storedBefore)
	t.check(RetrieveGlobalStorage(key) == storedBefore, "the stored server save time is restored")
	-- (a moment for the teleport limit, then back to a protection zone: where it was, or its temple)
	t.after(1600, function(t)
		local p2 = Player("Bot Tester 3")
		if p2 then
			p2:teleportTo(home)
		end
		t.check(p2 and p2:getPosition() == home, "Bot Tester 3 is back in a protection zone (" .. home:toString() .. ")")
		t.done()
	end)
end
