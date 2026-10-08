-- LunarisOT (the reward wall chat, 2026-10-07; owner D98 (2)): a server crash does not cost a daily reward streak. Real
-- Tibia (TibiaWiki "Daily Reward System"): in case of a server reset you do not lose your streak and have the chance to
-- keep it even after the next server save. The start notes the cycle the server runs in and its run's id; a clean stop
-- (the daily save, Ctrl+C, /closeserver) leaves that id in the global KV, which reaches the database with the stop's own
-- save. A start that finds the run before it not stopped cleanly forgives the cycles from that run's to its own: a claim
-- after it does not count them as missed (DailyReward.onServerStart, DailyReward.missedCycles in
-- data/modules/scripts/daily_reward/daily_reward.lua).
local start = GlobalEvent("TibiaOTDailyRewardGraceStart")

function start.onStartup()
	if DailyReward and DailyReward.onServerStart then
		DailyReward.onServerStart()
	end
	return true
end

start:register()

-- a new cycle while the server runs (when it does not stop at the daily save): noted within 5 minutes
local cycle = GlobalEvent("TibiaOTDailyRewardGraceCycle")

function cycle.onThink(interval)
	if DailyReward and DailyReward.onCycleCheck then
		DailyReward.onCycleCheck()
	end
	return true
end

cycle:interval(5 * 60 * 1000)
cycle:register()

local stop = GlobalEvent("TibiaOTDailyRewardGraceStop")

function stop.onShutdown()
	if DailyReward and DailyReward.onServerStop then
		DailyReward.onServerStop()
	end
	return true
end

stop:register()
