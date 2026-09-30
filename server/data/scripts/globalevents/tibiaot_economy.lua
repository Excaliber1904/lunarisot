-- TibiaOT: the daily economy snapshot's clock (data/libs/systems/economy.lua): two minutes after the start-up that
-- follows the 06:00 server save, and every hour in case the server did not restart (it is taken once per server day).
local startup = GlobalEvent("TibiaOTEconomyStartup")

function startup.onStartup()
	addEvent(Economy.daily, Economy.settings.startDelaySeconds * 1000)
	return true
end

startup:register()

local hourly = GlobalEvent("TibiaOTEconomyHourly")

function hourly.onThink(interval)
	Economy.daily()
	return true
end

hourly:interval(60 * 60 * 1000)
hourly:register()
