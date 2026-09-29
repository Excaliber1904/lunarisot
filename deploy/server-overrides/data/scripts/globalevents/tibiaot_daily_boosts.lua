-- TibiaOT: the daily boosted creature and boss (data/libs/systems/daily_boosts.lua). At start-up the day's pair joins
-- the 30-day history and the boosted boss's cooldowns are reset for everyone (once per day); the spawn list the next
-- pick needs is read now, not during the server save.
local dailyBoosts = GlobalEvent("TibiaOTDailyBoosts")

function dailyBoosts.onStartup()
	DailyBoosts.spawnedNames()
	DailyBoosts.onStartup()
	return true
end

dailyBoosts:register()