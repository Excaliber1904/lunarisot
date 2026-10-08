-- The daily reward's crash grace after a real crash of server 2 (the reward wall chat, 2026-10-07; owner D98 (2);
-- TibiaWiki "Daily Reward System": in case of a server reset you do not lose your streak). deploy\tests\
-- rw_grace_crash.ps1 runs it after a kill and a start: the start found the run before it not stopped cleanly and
-- forgave this cycle (the killed run's cycle), and noted its own cycle and run; a character that claimed in the cycle
-- before and claims in the next one misses nothing (with the list empty it would miss this one). The module is the one
-- the start loaded (no dofile). Bot Tester 3: its claim mark is put back.
-- Run: run.ps1 -Server 2 -Bots 3 -Seconds 20 rw_grace_check (after rw_grace_crash.ps1's kill and start)
return function(t)
	local p = Player("Bot Tester 3")
	if not t.check(p ~= nil, "Bot Tester 3 is online") then
		return t.done()
	end
	if not t.check(DailyReward.onServerStart ~= nil and DailyReward.cycleIndex ~= nil, "the crash grace is loaded") then
		return t.done()
	end
	local now = os.time()
	local cycle = DailyReward.cycleIndex(now)
	local running, runId = RetrieveGlobalStorage(DailyReward.runningKey), RetrieveGlobalStorage(DailyReward.runIdKey)
	t.check(running == cycle and runId <= now and now - runId < 600, "the start noted the cycle it runs in (" .. running .. ") and its run (" .. (now - runId) .. " s ago)")
	local listed = false
	for _, c in ipairs(DailyReward.forgiven or {}) do
		if c == cycle then
			listed = true
		end
	end
	t.check(listed, "this cycle is forgiven after the crash (" .. cycle .. " in {" .. table.concat(DailyReward.forgiven or {}, ",") .. "})")

	-- the effect: the last claim in the cycle before this one, the next claim in the cycle after it (the module's clock,
	-- os.time, set for a moment)
	local S = DailyReward.storages
	local saved = p:getStorageValue(S.avoidDouble)
	local before = GetScheduledLastServerSave(GetScheduledLastServerSave(now) - 3600)
	local after = GetScheduledNextServerSave(now) + 3600
	p:setStorageValue(S.avoidDouble, before)
	local realTime = os.time
	local list = DailyReward.forgiven
	os.time = function(date)
		if date == nil then
			return after
		end
		return realTime(date)
	end
	local ok, missed = pcall(DailyReward.missedCycles, p)
	DailyReward.forgiven = {}
	local ok2, missedWithout = pcall(DailyReward.missedCycles, p)
	DailyReward.forgiven = list
	os.time = realTime
	p:setStorageValue(S.avoidDouble, saved)
	t.check(ok and missed == 0, "a claim in the next cycle misses nothing (" .. tostring(missed) .. ")")
	t.check(ok2 and missedWithout == 1, "without the grace it would miss this cycle (" .. tostring(missedWithout) .. ")")
	t.check(p:getStorageValue(S.avoidDouble) == saved, "Bot Tester 3's claim mark is put back")
	-- (read again from the database at its next use: rw_grace_crash.ps1 puts the grace keys back after this test)
	DailyReward.forgiven = nil
	t.done()
end
