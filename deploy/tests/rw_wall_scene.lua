-- The server half of the Lunaris Client's Reward Wall test (the reward wall chat, 2026-10-07): run by
-- deploy\ltc\feasibility\rewardwall-run.ps1 on server 2 (run.ps1 -Server 2 -Seconds 240 rw_wall_scene) while the test
-- client plays "Reward Tester". Waits for the character, then gives it a known daily reward state and tells its client:
--   "[rw-scene] open": the lane at day 3 (days 1-2 collected), streak 3, 2 jokers, 5 Instant Reward Access, today's
--   reward not yet collected (yesterday's was);
--   75 s later "[rw-scene] taken": today's reward collected (the lane at day 4);
--   60 s later the character's state is put back (nothing of the daily reward) and "[rw-scene] done".
-- The client's half (deploy\ltc\feasibility\rewardwall_test\) waits for each line before it opens the wall again.
return function(t)
	local name = "Reward Tester"
	local S = DailyReward.storages
	local function tell(p, text)
		p:sendTextMessage(MESSAGE_STATUS, "[rw-scene] " .. text)
		t.log("told the client: " .. text)
	end
	local function putBack(p)
		for _, key in ipairs({ S.avoidDouble, S.currentDayStreak, S.nextRewardTime, S.collectionTokens, S.jokerTokens, S.notifyReset, S.avoidDoubleJoker }) do
			p:setStorageValue(key, -1)
		end
		p:kv():scoped("daily-reward"):remove("streak")
	end

	local tries = 0
	local function waitOnline(t)
		local p = Player(name)
		if not p then
			tries = tries + 1
			if tries > 150 then
				t.check(false, name .. " came online within 150 s")
				return t.done()
			end
			return t.after(1000, waitOnline)
		end
		-- (a moment after the login: the login's own daily reward step runs first)
		t.after(3000, function(t)
			local p1 = Player(name)
			if not p1 then
				t.check(false, name .. " stayed online")
				return t.done()
			end
			local lastSave = GetDailyRewardLastServerSave()
			p1:setStorageValue(S.avoidDouble, lastSave - 86400)
			p1:setStorageValue(S.currentDayStreak, 2)
			p1:setStorageValue(S.nextRewardTime, lastSave + DailyReward.serverTimeThreshold)
			p1:setStorageValue(S.collectionTokens, 5)
			p1:setStorageValue(S.jokerTokens, 2)
			p1:kv():scoped("daily-reward"):set("streak", 3)
			t.check(not DailyReward.isRewardTaken(p1:getId()) and p1:getStreakLevel() == 3, "the open state: day 3, streak 3, not collected today")
			tell(p1, "open")
			t.after(75000, function(t)
				local p2 = Player(name)
				if not p2 then
					t.check(false, name .. " stayed online for the second state")
					return t.done()
				end
				p2:setStorageValue(S.avoidDouble, GetDailyRewardLastServerSave())
				p2:setStorageValue(S.currentDayStreak, 3)
				p2:kv():scoped("daily-reward"):set("streak", 4)
				t.check(DailyReward.isRewardTaken(p2:getId()), "the taken state: today's reward collected, the lane at day 4, streak 4")
				tell(p2, "taken")
				t.after(60000, function(t)
					local p3 = Player(name)
					if p3 then
						putBack(p3)
						tell(p3, "done")
					end
					t.check(p3 ~= nil, name .. "'s daily reward state is put back")
					t.done()
				end)
			end)
		end)
	end
	waitOnline(t)
end
