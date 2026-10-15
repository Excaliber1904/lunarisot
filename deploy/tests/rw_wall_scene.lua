-- The server half of the Lunaris Client's Reward Wall test (the reward wall chat, 2026-10-07): run by
-- deploy\ltc\feasibility\rewardwall-run.ps1 on server 2 (run.ps1 -Server 2 -Seconds 450 rw_wall_scene) while the test
-- client plays "Reward Tester". Waits for the character, then gives it a known daily reward state and tells its client:
--   "[rw-scene] open": the lane at day 3 (days 1-2 collected), streak 3, 2 jokers, 5 Instant Reward Access, today's
--   reward not yet collected (yesterday's was);
--   75 s later "[rw-scene] taken": today's reward collected (the lane at day 4);
--   (chat D, 2026-10-15) 60 s later the streak's states before a claim, 30 s each, as CipSoft's client shows them:
--   "[rw-scene] first" (never claimed, no joker), "missed" (one server save cycle missed, 1 joker: the claim takes it,
--   none left over), "protected" (one missed, 2 jokers), "expired" (one missed, no joker);
--   then "[rw-scene] shrine" (2026-10-08): beside a reward shrine with day 7 open, the wall opened as the shrine
--   opens it; the client clicks today's reward, and the claim must arrive within 45 s with no Instant Reward Access spent;
--   then the character's state is put back (nothing of the daily reward; its XP boost, place and history rows as they
--   were) and "[rw-scene] done".
-- The client's half (deploy\ltc\feasibility\rewardwall_test\) waits for each line before it opens the wall again.
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rw_crash_lib.lua")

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
				-- (chat D, 2026-10-15) the streak's states before a claim: each set, checked by the datapack's own count of
				-- missed cycles, and told; the client opens the wall itself
				local states = {
					{ word = "first", missed = nil, jokers = 0 },
					{ word = "missed", missed = 1, jokers = 1 },
					{ word = "protected", missed = 1, jokers = 2 },
					{ word = "expired", missed = 1, jokers = 0 },
				}
				local function streakState(t, i, nextStep)
					local s = states[i]
					if not s then
						return nextStep(t)
					end
					local p = Player(name)
					if not p then
						t.check(false, name .. " stayed online for the state " .. s.word)
						return t.done()
					end
					-- (the cycle's start as the code under test takes it: DailyReward.isRewardTaken, missedCycles)
					local lastSave = DailyReward.cycleStart()
					p:setStorageValue(S.currentDayStreak, 2)
					p:setStorageValue(S.jokerTokens, s.jokers)
					if s.missed then
						p:kv():scoped("daily-reward"):set("streak", 3)
						-- (cycles the server forgave after an unclean stop do not count: the claim goes further back until one
						-- cycle counts as missed)
						for back = 2, 8 do
							p:setStorageValue(S.avoidDouble, lastSave - back * 86400)
							if DailyReward.missedCycles(p) >= s.missed then
								break
							end
						end
					else
						p:setStorageValue(S.avoidDouble, -1)
						p:kv():scoped("daily-reward"):set("streak", 0)
					end
					local missed = DailyReward.missedCycles(p)
					t.check(not DailyReward.isRewardTaken(p:getId()) and missed == (s.missed or 0) and p:getJokerTokens() == s.jokers,
						string.format("the state %s: %d missed cycle(s) (expected %d), %d joker(s), not collected", s.word, missed, s.missed or 0, p:getJokerTokens()))
					tell(p, s.word)
					t.after(30000, function(t)
						streakState(t, i + 1, nextStep)
					end)
				end
				-- (the reward wall chat, 2026-10-08) the wall opened from a reward shrine with day 7 open (a fixed reward,
				-- the XP boost): the client's click claims it, free, with no Instant Reward Access box and none spent
				local shrineStep
				t.after(60000, function(t)
					streakState(t, 1, shrineStep)
				end)
				shrineStep = function(t)
					local p3 = Player(name)
					if not p3 then
						t.check(false, name .. " stayed online for the shrine")
						return t.done()
					end
					local back = p3:getPosition()
					local boost = { time = p3:getXpBoostTime(), percent = p3:getXpBoostPercent(), left = p3:kv():get("daily-reward-xp-boost") or false,
						untilTime = p3:kv():get("daily-reward-xp-boost-expires") or false }
					local historyId = 0
					local rid = db.storeQuery("SELECT MAX(`id`) AS `id` FROM `daily_reward_history`")
					if rid then
						historyId = Result.getNumber(rid, "id")
						Result.free(rid)
					end
					local function finish(t, p)
						if p then
							db.query("DELETE FROM `daily_reward_history` WHERE `id` > " .. historyId .. " AND `player_id` = " .. p:getGuid())
							p:setXpBoostTime(boost.time)
							p:setXpBoostPercent(boost.percent)
							for key, value in pairs({ ["daily-reward-xp-boost"] = boost.left, ["daily-reward-xp-boost-expires"] = boost.untilTime }) do
								if value == false then
									p:kv():remove(key)
								else
									p:kv():set(key, value)
								end
							end
							p:teleportTo(back)
							putBack(p)
							tell(p, "done")
						end
						t.check(p ~= nil, name .. "'s daily reward state is put back")
						t.done()
					end
					local spot = RwCrash.besideShrine(p3)
					if not t.check(spot ~= nil, "a free square beside a reward shrine") then
						return finish(t, p3)
					end
					p3:teleportTo(spot)
					local lastSave = GetDailyRewardLastServerSave()
					p3:setStorageValue(S.avoidDouble, lastSave - 86400)
					p3:setStorageValue(S.currentDayStreak, 6)
					p3:setStorageValue(S.collectionTokens, 5)
					p3:kv():scoped("daily-reward"):set("streak", 6)
					t.check(not DailyReward.isRewardTaken(p3:getId()), "the shrine state: day 7 open, 5 Instant Reward Access")
					DailyReward.loadDailyReward(p3, 0) -- the wall as a shrine opens it
					tell(p3, "shrine")
					local waited = 0
					local function claimed(t)
						local p4 = Player(name)
						if p4 and not DailyReward.isRewardTaken(p4:getId()) and waited < 45 then
							waited = waited + 1
							return t.after(1000, claimed)
						end
						t.check(p4 ~= nil and DailyReward.isRewardTaken(p4:getId()) and p4:getCollectionTokens() == 5,
							"at the shrine the client's click claimed day 7, with no Instant Reward Access spent (" .. tostring(p4 and p4:getCollectionTokens()) .. " left)")
						finish(t, p4)
					end
					t.after(1000, claimed)
				end
			end)
		end)
	end
	waitOnline(t)
end
